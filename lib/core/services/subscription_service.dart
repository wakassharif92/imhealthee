import 'dart:io';
import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/models/subscription_status_model.dart';
import '../../modules/profile/controllers/subscription_controller.dart';
import '../../modules/profile/views/subscription_view.dart';
import '../config/app_config.dart';
import 'analytics_service.dart';
import 'remote_config_service.dart';
import 'session_service.dart';

class PurchaseCancelledException implements Exception {
  const PurchaseCancelledException();

  @override
  String toString() => 'PurchaseCancelledException';
}

class StoreProductsStatus {
  const StoreProductsStatus({
    required this.storeAvailable,
    required this.monthlyAvailable,
    required this.yearlyAvailable,
    this.monthlyPrice,
    this.yearlyPrice,
    this.monthlyOriginalPrice,
    this.yearlyOriginalPrice,
    this.errorMessage,
    this.notFoundIds = const [],
  });

  final bool storeAvailable;
  final bool monthlyAvailable;
  final bool yearlyAvailable;
  final String? monthlyPrice;
  final String? yearlyPrice;
  // Full/original-tier price, always fetched regardless of whether the
  // offer is currently active — used to show a crossed-out reference price
  // alongside the currently-sellable price when the offer is on.
  final String? monthlyOriginalPrice;
  final String? yearlyOriginalPrice;
  final String? errorMessage;
  final List<String> notFoundIds;

  bool get canPurchaseMonthly => storeAvailable && monthlyAvailable;
  bool get canPurchaseYearly => storeAvailable && yearlyAvailable;
  bool get hasAllProducts => canPurchaseMonthly && canPurchaseYearly;
}

class SubscriptionService extends GetxService {
  SubscriptionService(
    this._prefs, {
    InAppPurchase? inAppPurchase,
    SupabaseClient? client,
  })  : _inAppPurchase = inAppPurchase ?? InAppPurchase.instance,
        _client = client ?? Supabase.instance.client;

  final SharedPreferences _prefs;
  final InAppPurchase _inAppPurchase;
  final SupabaseClient _client;

  static const _planKey = 'subscription_plan_v1';
  static const _startedAtKey = 'subscription_started_at_v1';
  static const _renewalDateKey = 'subscription_renewal_date_v1';
  static const _cancelAtKey = 'subscription_cancel_at_v1';
  static const _willCancelKey = 'subscription_will_cancel_v1';
  static const _usagePeriodKey = 'subscription_usage_period_v2';
  static const _creditsUsedKey = 'subscription_credits_used_v2';

  final currentStatus = Rxn<SubscriptionStatusModel>();

  StreamSubscription<List<PurchaseDetails>>? _purchaseSubscription;
  final Map<String, Completer<SubscriptionStatusModel>> _purchaseCompleters =
      {};
  Completer<SubscriptionStatusModel>? _restoreCompleter;
  bool _storeInitialized = false;
  bool _storeAvailable = false;
  final Map<String, ProductDetails> _products = {};

  SessionService get _session => Get.find<SessionService>();
  RemoteConfigService get _remoteConfig => Get.find<RemoteConfigService>();

  String get _storeName {
    if (Platform.isIOS) return 'App Store';
    if (Platform.isAndroid) return 'Google Play';
    return 'store';
  }

  Future<SubscriptionStatusModel> loadStatus() async {
    await _ensureStoreInitialized();
    await _normalizeLocalState();

    try {
      final remote = await _readRemoteStatus();
      if (remote != null) {
        await _cacheStatus(remote);
        currentStatus.value = remote;
        return remote;
      }
    } catch (_) {
      // Fall back to cached local state when network or backend is unavailable.
    }

    final local = _readLocalStatus();
    currentStatus.value = local;
    return local;
  }

  Future<SubscriptionStatusModel> buyPlan(SubscriptionPlan plan) async {
    if (!Platform.isIOS && !Platform.isAndroid) {
      throw Exception('Memberships are available on iPhone and Android only.');
    }
    await _ensureStoreInitialized();
    if (!_storeAvailable) {
      throw Exception('$_storeName purchases are not available right now.');
    }

    final productId = _productIdForPlan(plan);
    await _loadProduct(productId);
    final product = _products[productId];
    if (product == null) {
      throw Exception('Could not load the selected membership plan.');
    }

    final userId = _session.userId.value;
    if (userId.isEmpty) {
      throw Exception('Sign in before buying a membership.');
    }

    final completer = Completer<SubscriptionStatusModel>();
    _purchaseCompleters[productId] = completer;

    final launched = await _inAppPurchase.buyNonConsumable(
      purchaseParam: PurchaseParam(
        productDetails: product,
        applicationUserName: _appAccountTokenForUser(userId),
      ),
    );

    if (!launched) {
      _purchaseCompleters.remove(productId);
      throw Exception('Could not start the $_storeName purchase flow.');
    }

    return completer.future.timeout(
      const Duration(minutes: 2),
      onTimeout: () {
        _purchaseCompleters.remove(productId);
        throw Exception('The purchase is taking too long. Please try again.');
      },
    );
  }

  Future<SubscriptionStatusModel> restorePurchases() async {
    if (!Platform.isIOS && !Platform.isAndroid) {
      throw Exception(
          'Membership restore is available on iPhone and Android only.');
    }
    await _ensureStoreInitialized();
    if (!_storeAvailable) {
      throw Exception('$_storeName purchases are not available right now.');
    }

    _restoreCompleter = Completer<SubscriptionStatusModel>();
    await _inAppPurchase.restorePurchases();

    return _restoreCompleter!.future.timeout(
      const Duration(seconds: 25),
      onTimeout: () async {
        _restoreCompleter = null;
        final status = await loadStatus();
        if (status.isPremium) {
          return status;
        }
        throw Exception('No active membership was found to restore.');
      },
    );
  }

  Future<StoreProductsStatus> loadStoreProductsStatus() async {
    if (!Platform.isIOS && !Platform.isAndroid) {
      return const StoreProductsStatus(
        storeAvailable: false,
        monthlyAvailable: false,
        yearlyAvailable: false,
        errorMessage: 'Memberships are available on iPhone and Android only.',
      );
    }

    await _ensureStoreInitialized();
    if (!_storeAvailable) {
      return StoreProductsStatus(
        storeAvailable: false,
        monthlyAvailable: false,
        yearlyAvailable: false,
        errorMessage: '$_storeName purchases are not available right now.',
      );
    }

    final response = await _inAppPurchase.queryProductDetails({
      AppConfig.monthlyOfferProductId,
      AppConfig.yearlyOfferProductId,
      AppConfig.monthlyOriginalProductId,
      AppConfig.yearlyOriginalProductId,
    });

    if (response.error != null) {
      return StoreProductsStatus(
        storeAvailable: true,
        monthlyAvailable: false,
        yearlyAvailable: false,
        errorMessage: response.error!.message,
      );
    }

    for (final product in response.productDetails) {
      _products[product.id] = product;
    }

    final offerActive = _remoteConfig.isOfferActive.value;
    final monthlySellingId = offerActive
        ? AppConfig.monthlyOfferProductId
        : AppConfig.monthlyOriginalProductId;
    final yearlySellingId = offerActive
        ? AppConfig.yearlyOfferProductId
        : AppConfig.yearlyOriginalProductId;

    // Only the pair actually being sold needs to resolve for the plan to
    // be purchasable — the other tier's product is just used for the
    // crossed-out reference price and doesn't block purchase if missing.
    final requiredNotFound = response.notFoundIDs
        .where((id) => id == monthlySellingId || id == yearlySellingId)
        .toList();

    return StoreProductsStatus(
      storeAvailable: true,
      monthlyAvailable: _products.containsKey(monthlySellingId),
      yearlyAvailable: _products.containsKey(yearlySellingId),
      notFoundIds: response.notFoundIDs,
      monthlyPrice: _products[monthlySellingId]?.price,
      yearlyPrice: _products[yearlySellingId]?.price,
      monthlyOriginalPrice:
          _products[AppConfig.monthlyOriginalProductId]?.price,
      yearlyOriginalPrice:
          _products[AppConfig.yearlyOriginalProductId]?.price,
      errorMessage: requiredNotFound.isNotEmpty
          ? '$_storeName could not load: ${requiredNotFound.join(', ')}.'
          : null,
    );
  }

  Future<SubscriptionStatusModel> cancelMembership() async {
    if (!Platform.isIOS && !Platform.isAndroid) {
      throw Exception(
          'Membership management is available on iPhone and Android only.');
    }
    final url = Platform.isAndroid
        ? 'https://play.google.com/store/account/subscriptions'
        : 'https://apps.apple.com/account/subscriptions';
    final opened = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
    if (!opened) {
      throw Exception('Could not open $_storeName subscription settings.');
    }
    return loadStatus();
  }

  /// Looked up lazily and tolerantly — analytics must never be a hard
  /// dependency of billing.
  AnalyticsService? get _analytics => Get.isRegistered<AnalyticsService>()
      ? Get.find<AnalyticsService>()
      : null;

  Future<bool> canUseAi({
    required int cost,
    String featureName = 'AI insights',
    bool showDialog = true,
  }) async {
    final status = await loadStatus();
    if (status.remainingCredits >= cost) {
      return true;
    }
    // Recorded whether or not the dialog is shown: this is the signal that
    // tells you which feature people actually run out on, which is what makes
    // pricing a measurement instead of a guess.
    _analytics?.outOfCredits(featureName);
    if (showDialog) {
      // Reached at the moment the user wanted something specific, so the
      // dialog names that thing and what they would get back, rather than
      // announcing a generic limit and leaving them to work out why it
      // matters.
      await _showLimitDialog(
        title: 'Out of AI credits',
        message:
            'You have used all your AI credits, so $featureName cannot run '
            'right now.\n\nThey reset on ${_renewalDateLabel(status)}. '
            'Upgrading gives you ${status.upgradeCreditsLabel} a month, so '
            'this keeps working.',
      );
    }
    return false;
  }

  Future<void> consumeAi({required int cost}) async {
    final status = await loadStatus();
    await _incrementUsage(status.creditsUsed + cost);
  }

  Future<bool> canAddProfile(int currentProfiles) async {
    final status = await loadStatus();
    final limit = status.profileLimit;
    if (limit == null || currentProfiles < limit) {
      return true;
    }

    await _showLimitDialog(
      title: 'Profile limit reached',
      message:
          'Free membership includes 2 profiles. Upgrade to add more family profiles.',
    );
    return false;
  }

  Future<void> _incrementUsage(int creditsUsed) async {
    final now = DateTime.now();
    final plan = _planFromString(_prefs.getString(_planKey));
    final startedAt = _dateFromString(_prefs.getString(_startedAtKey)) ?? now;
    final periodKey = _periodKeyFor(plan, startedAt, now);

    await _prefs.setString(_usagePeriodKey, periodKey);
    await _prefs.setInt(_creditsUsedKey, creditsUsed);

    final userId = _session.userId.value;
    if (userId.isNotEmpty) {
      try {
        await _client.from(AppConfig.subscriptionUsageTable).upsert(
          {
            'user_id': userId,
            'period_key': periodKey,
            'credits_used': creditsUsed,
          },
          onConflict: 'user_id,period_key',
        );
      } catch (_) {
        // Keep usage functional even when remote sync is temporarily unavailable.
      }
    }

    final localStatus = _readLocalStatus();
    currentStatus.value = localStatus;
    _analytics?.setUserProperty('plan', localStatus.planName);
  }

  Future<void> _ensureStoreInitialized() async {
    if (_storeInitialized) {
      return;
    }

    _storeAvailable = await _inAppPurchase.isAvailable();
    _purchaseSubscription = _inAppPurchase.purchaseStream.listen(
      _handlePurchaseUpdates,
      onError: (_) {
        for (final completer in _purchaseCompleters.values) {
          if (!completer.isCompleted) {
            completer.completeError(
              Exception('The $_storeName purchase stream failed.'),
            );
          }
        }
        _purchaseCompleters.clear();
        if (_restoreCompleter != null && !_restoreCompleter!.isCompleted) {
          _restoreCompleter!.completeError(
            Exception('Could not restore purchases right now.'),
          );
          _restoreCompleter = null;
        }
      },
    );

    _storeInitialized = true;
  }

  Future<void> _loadProduct(String productId) async {
    if (_products.containsKey(productId)) {
      return;
    }

    final response = await _inAppPurchase.queryProductDetails({productId});

    if (response.error != null) {
      throw Exception(response.error!.message);
    }

    for (final product in response.productDetails) {
      _products[product.id] = product;
    }

    if (!_products.containsKey(productId)) {
      final missing = response.notFoundIDs.isEmpty
          ? productId
          : response.notFoundIDs.join(', ');
      throw Exception('$_storeName could not load: $missing.');
    }
  }

  Future<void> _handlePurchaseUpdates(
    List<PurchaseDetails> purchases,
  ) async {
    for (final purchase in purchases) {
      try {
        if (purchase.status == PurchaseStatus.pending) {
          continue;
        }

        if (purchase.status == PurchaseStatus.error) {
          _completePurchaseWithError(
            purchase.productID,
            purchase.error?.message ?? 'The $_storeName purchase failed.',
          );
          continue;
        }

        if (purchase.status == PurchaseStatus.canceled) {
          _completePurchaseWithException(
            purchase.productID,
            const PurchaseCancelledException(),
          );
          continue;
        }

        if (purchase.status == PurchaseStatus.purchased ||
            purchase.status == PurchaseStatus.restored) {
          final status = await _syncPurchaseToServer(purchase);
          if (purchase.pendingCompletePurchase) {
            await _inAppPurchase.completePurchase(purchase);
          }
          // Only on a genuinely new purchase — a restore is the same person
          // reinstalling and would otherwise inflate conversion.
          if (purchase.status == PurchaseStatus.purchased) {
            _analytics?.subscriptionStarted(status.planName);
          }
          _completePurchase(purchase.productID, status);
          continue;
        }
      } catch (error) {
        _completePurchaseWithError(purchase.productID, '$error');
      }
    }
  }

  Future<SubscriptionStatusModel> _syncPurchaseToServer(
    PurchaseDetails purchase,
  ) async {
    final userId = _session.userId.value;
    final plan = _planFromProductId(purchase.productID);
    final fallback = await _buyPlanLocal(plan);

    try {
      await _client.functions.invoke(
        Platform.isAndroid
            ? AppConfig.googlePlaySyncFunctionName
            : AppConfig.appleIapSyncFunctionName,
        body: {
          'user_id': userId,
          'app_account_token': _appAccountTokenForUser(userId),
          'product_id': purchase.productID,
          'purchase_id': purchase.purchaseID,
          'store': Platform.isAndroid ? 'google_play' : 'app_store',
          'status': purchase.status.name,
          'transaction_date': purchase.transactionDate,
          'verification_data': {
            'local': purchase.verificationData.localVerificationData,
            'server': purchase.verificationData.serverVerificationData,
            'source': purchase.verificationData.source,
          },
        },
      );
    } catch (_) {
      currentStatus.value = fallback;
      return fallback;
    }

    return loadStatus();
  }

  Future<SubscriptionStatusModel?> _readRemoteStatus() async {
    final userId = _session.userId.value;
    if (userId.isEmpty) {
      return null;
    }

    final membership = await _client
        .from(AppConfig.subscriptionTable)
        .select()
        .eq('user_id', userId)
        .maybeSingle();

    final testOverride = await _readTestAccountOverride(userId);
    if (testOverride != null) {
      final now = DateTime.now();
      final plan = _planFromString('${testOverride['plan'] ?? 'yearly'}');
      final renewalDate =
          _dateFromString('${testOverride['expires_at'] ?? ''}') ??
              now.add(const Duration(days: 365));
      final startedAt = _dateFromString('${testOverride['created_at'] ?? ''}') ??
          DateTime(now.year, now.month, now.day);
      final usage = await _client
          .from(AppConfig.subscriptionUsageTable)
          .select()
          .eq('user_id', userId)
          .eq('period_key', _periodKeyFor(plan, startedAt, now))
          .maybeSingle();
      return SubscriptionStatusModel(
        plan: plan,
        startedAt: startedAt,
        renewalDate: renewalDate,
        nextRefillDate: renewalDate,
        creditsUsed: (usage?['credits_used'] as num?)?.toInt() ?? 0,
        profileLimit: (testOverride['profile_limit'] as num?)?.toInt() ??
            _profileLimitForPlan(plan),
        willCancelAtPeriodEnd: false,
        creditLimitOverride: (testOverride['credit_limit'] as num?)?.toInt(),
        cancelAt: renewalDate,
      );
    }

    if (membership == null) {
      final local = _readLocalStatus();
      final now = DateTime.now();
      final usage = await _client
          .from(AppConfig.subscriptionUsageTable)
          .select()
          .eq('user_id', userId)
          .eq(
            'period_key',
            _periodKeyFor(SubscriptionPlan.free, local.startedAt, now),
          )
          .maybeSingle();
      return SubscriptionStatusModel(
        plan: SubscriptionPlan.free,
        startedAt: local.startedAt,
        renewalDate: local.renewalDate,
        nextRefillDate: local.nextRefillDate,
        creditsUsed:
            (usage?['credits_used'] as num?)?.toInt() ?? local.creditsUsed,
        profileLimit: _profileLimitForPlan(SubscriptionPlan.free),
        willCancelAtPeriodEnd: false,
      );
    }

    final plan = _planFromString('${membership['plan'] ?? 'free'}');
    final statusValue = '${membership['status'] ?? 'free'}';
    final renewalDate =
        _dateFromString('${membership['renewal_date'] ?? ''}') ??
            DateTime.now().add(const Duration(days: 30));
    final startedAt =
        _dateFromString('${membership['started_at'] ?? ''}') ?? DateTime.now();

    final hasPremiumAccess = plan != SubscriptionPlan.free &&
        renewalDate.isAfter(DateTime.now()) &&
        !{'expired', 'revoked', 'refunded'}.contains(statusValue);

    final effectivePlan = hasPremiumAccess ? plan : SubscriptionPlan.free;
    final now = DateTime.now();
    // Once a paid plan lapses, the free-tier credit cycle is anchored to
    // the day it lapsed (renewalDate), not a shared calendar boundary.
    final nextRefillDate = effectivePlan == SubscriptionPlan.free && !hasPremiumAccess
        ? DateTime(renewalDate.year, renewalDate.month + 1, renewalDate.day)
        : renewalDate;

    final periodAnchor =
        effectivePlan == SubscriptionPlan.free && !hasPremiumAccess
            ? renewalDate
            : startedAt;
    final usage = await _client
        .from(AppConfig.subscriptionUsageTable)
        .select()
        .eq('user_id', userId)
        .eq('period_key', _periodKeyFor(effectivePlan, periodAnchor, now))
        .maybeSingle();

    return SubscriptionStatusModel(
      plan: effectivePlan,
      startedAt: startedAt,
      renewalDate: renewalDate,
      nextRefillDate: nextRefillDate,
      creditsUsed: (usage?['credits_used'] as num?)?.toInt() ?? 0,
      profileLimit: _profileLimitForPlan(effectivePlan),
      willCancelAtPeriodEnd:
          membership['will_cancel_at_period_end'] as bool? ?? false,
      cancelAt: _dateFromString('${membership['cancel_at'] ?? ''}'),
    );
  }

  Future<Map<String, dynamic>?> _readTestAccountOverride(String userId) async {
    try {
      final appUser = await _client
          .from(AppConfig.appUsersTable)
          .select('email')
          .eq('app_user_id', userId)
          .maybeSingle();
      final email = '${appUser?['email'] ?? ''}'.trim().toLowerCase();
      final nowIso = DateTime.now().toUtc().toIso8601String();

      var query = _client
          .from(AppConfig.subscriptionTestAccountsTable)
          .select()
          .eq('is_active', true);

      if (email.isNotEmpty) {
        query = query.or('user_id.eq.$userId,email.eq.$email');
      } else {
        query = query.eq('user_id', userId);
      }

      final rows = await query
          .or('expires_at.is.null,expires_at.gt.$nowIso')
          .order('created_at', ascending: false)
          .limit(1);
      if (rows.isEmpty) {
        return null;
      }
      return Map<String, dynamic>.from(rows.first as Map);
    } catch (_) {
      return null;
    }
  }

  Future<void> _cacheStatus(SubscriptionStatusModel status) async {
    await _prefs.setString(_planKey, status.plan.name);
    await _prefs.setString(_startedAtKey, status.startedAt.toIso8601String());
    await _prefs.setString(
        _renewalDateKey, status.renewalDate.toIso8601String());
    await _prefs.setString(
      _usagePeriodKey,
      _periodKeyFor(status.plan, status.startedAt, DateTime.now()),
    );
    await _prefs.setInt(_creditsUsedKey, status.creditsUsed);
    await _prefs.setBool(_willCancelKey, status.willCancelAtPeriodEnd);
    if (status.cancelAt != null) {
      await _prefs.setString(_cancelAtKey, status.cancelAt!.toIso8601String());
    } else {
      await _prefs.remove(_cancelAtKey);
    }
  }

  Future<SubscriptionStatusModel> _buyPlanLocal(SubscriptionPlan plan) async {
    final now = DateTime.now();
    final normalizedNow = DateTime(now.year, now.month, now.day);
    final renewal = plan == SubscriptionPlan.yearly
        ? DateTime(
            normalizedNow.year + 1,
            normalizedNow.month,
            normalizedNow.day,
          )
        : DateTime(
            normalizedNow.year,
            normalizedNow.month + 1,
            normalizedNow.day,
          );

    await _prefs.setString(_planKey, plan.name);
    await _prefs.setString(_startedAtKey, normalizedNow.toIso8601String());
    await _prefs.setString(_renewalDateKey, renewal.toIso8601String());
    await _prefs.remove(_cancelAtKey);
    await _prefs.setBool(_willCancelKey, false);
    await _prefs.setString(
      _usagePeriodKey,
      _periodKeyFor(plan, normalizedNow, normalizedNow),
    );
    await _prefs.setInt(_creditsUsedKey, 0);

    return _readLocalStatus();
  }

  Future<void> _normalizeLocalState() async {
    final now = DateTime.now();
    final plan = _planFromString(_prefs.getString(_planKey));
    final startedAt = _dateFromString(_prefs.getString(_startedAtKey)) ?? now;
    final renewalDate = _dateFromString(_prefs.getString(_renewalDateKey));
    final cancelAt = _dateFromString(_prefs.getString(_cancelAtKey));
    final willCancelAtPeriodEnd = _prefs.getBool(_willCancelKey) ?? false;

    // Free plans reset on the calendar month; paid plans only reset when
    // their billing cycle actually rolls over (handled below), not on an
    // arbitrary calendar boundary that may not match their renewal date.
    final currentPeriodKey = _periodKeyFor(plan, startedAt, now);
    final storedPeriodKey = _prefs.getString(_usagePeriodKey);
    if (storedPeriodKey != currentPeriodKey) {
      await _prefs.setString(_usagePeriodKey, currentPeriodKey);
      await _prefs.setInt(_creditsUsedKey, 0);
    }

    if (renewalDate != null && !now.isBefore(renewalDate)) {
      if (plan != SubscriptionPlan.free &&
          (willCancelAtPeriodEnd || cancelAt != null)) {
        await _resetLocalToFree(now);
        return;
      }

      final nextRenewal = plan == SubscriptionPlan.yearly
          ? DateTime(renewalDate.year + 1, renewalDate.month, renewalDate.day)
          : DateTime(renewalDate.year, renewalDate.month + 1, renewalDate.day);
      await _prefs.setString(_startedAtKey, renewalDate.toIso8601String());
      await _prefs.setString(_renewalDateKey, nextRenewal.toIso8601String());
      // The billing cycle just rolled over — fresh credits for the new cycle.
      await _prefs.setString(
        _usagePeriodKey,
        _periodKeyFor(plan, renewalDate, now),
      );
      await _prefs.setInt(_creditsUsedKey, 0);
    }
  }

  Future<void> _resetLocalToFree(DateTime now) async {
    final normalizedNow = DateTime(now.year, now.month, now.day);
    final renewal = DateTime(
      normalizedNow.year,
      normalizedNow.month + 1,
      normalizedNow.day,
    );
    await _prefs.setString(_planKey, SubscriptionPlan.free.name);
    await _prefs.setString(_startedAtKey, normalizedNow.toIso8601String());
    await _prefs.setString(_renewalDateKey, renewal.toIso8601String());
    await _prefs.remove(_cancelAtKey);
    await _prefs.setBool(_willCancelKey, false);
    await _prefs.setString(
      _usagePeriodKey,
      _periodKeyFor(SubscriptionPlan.free, normalizedNow, normalizedNow),
    );
    await _prefs.setInt(_creditsUsedKey, 0);
  }

  SubscriptionStatusModel _readLocalStatus() {
    final now = DateTime.now();
    final normalizedNow = DateTime(now.year, now.month, now.day);
    final plan = _planFromString(_prefs.getString(_planKey));
    final startedAt =
        _dateFromString(_prefs.getString(_startedAtKey)) ?? normalizedNow;
    final renewalDate = _dateFromString(_prefs.getString(_renewalDateKey)) ??
        DateTime(
          normalizedNow.year,
          normalizedNow.month + 1,
          normalizedNow.day,
        );

    return SubscriptionStatusModel(
      plan: plan,
      startedAt: startedAt,
      renewalDate: renewalDate,
      // Free plan's "renewal" IS its credit refill — anchored to signup
      // day, same as paid plans, not a shared calendar boundary.
      nextRefillDate: renewalDate,
      creditsUsed: _prefs.getInt(_creditsUsedKey) ?? 0,
      profileLimit: _profileLimitForPlan(plan),
      willCancelAtPeriodEnd: _prefs.getBool(_willCancelKey) ?? false,
      cancelAt: _dateFromString(_prefs.getString(_cancelAtKey)),
    );
  }

  void _completePurchase(String productId, SubscriptionStatusModel status) {
    final completer = _purchaseCompleters.remove(productId);
    if (completer != null && !completer.isCompleted) {
      completer.complete(status);
    }
    if (_restoreCompleter != null && !_restoreCompleter!.isCompleted) {
      _restoreCompleter!.complete(status);
      _restoreCompleter = null;
    }
  }

  void _completePurchaseWithError(String productId, String message) {
    _completePurchaseWithException(productId, Exception(message));
  }

  void _completePurchaseWithException(String productId, Object error) {
    final completer = _purchaseCompleters.remove(productId);
    if (completer != null && !completer.isCompleted) {
      completer.completeError(error);
    }
    if (_restoreCompleter != null && !_restoreCompleter!.isCompleted) {
      _restoreCompleter!.completeError(error);
      _restoreCompleter = null;
    }
  }

  SubscriptionPlan _planFromProductId(String productId) {
    if (productId == AppConfig.monthlyOfferProductId ||
        productId == AppConfig.monthlyOriginalProductId ||
        productId == AppConfig.legacyMonthlySubscriptionProductId ||
        productId == 'imh_1m') {
      return SubscriptionPlan.monthly;
    }
    if (productId == AppConfig.yearlyOfferProductId ||
        productId == AppConfig.yearlyOriginalProductId ||
        productId == AppConfig.legacyYearlySubscriptionProductId ||
        productId == 'imh_12m') {
      return SubscriptionPlan.yearly;
    }
    return SubscriptionPlan.free;
  }

  int _profileLimitForPlan(SubscriptionPlan plan) {
    switch (plan) {
      case SubscriptionPlan.free:
        return 2;
      case SubscriptionPlan.monthly:
      case SubscriptionPlan.yearly:
        return 4;
    }
  }

  String _productIdForPlan(SubscriptionPlan plan) {
    final offerActive = _remoteConfig.isOfferActive.value;
    switch (plan) {
      case SubscriptionPlan.monthly:
        return offerActive
            ? AppConfig.monthlyOfferProductId
            : AppConfig.monthlyOriginalProductId;
      case SubscriptionPlan.yearly:
        return offerActive
            ? AppConfig.yearlyOfferProductId
            : AppConfig.yearlyOriginalProductId;
      case SubscriptionPlan.free:
        throw Exception('Free plan does not have a store product.');
    }
  }

  SubscriptionPlan _planFromString(String? value) {
    switch (value) {
      case 'monthly':
        return SubscriptionPlan.monthly;
      case 'yearly':
        return SubscriptionPlan.yearly;
      case 'free':
      default:
        return SubscriptionPlan.free;
    }
  }

  DateTime? _dateFromString(String? value) {
    if (value == null || value.isEmpty || value == 'null') {
      return null;
    }
    return DateTime.tryParse(value);
  }

  /// Every plan — free included — is anchored to its own cycle start date
  /// (signup day for free, purchase/renewal day for paid), not a shared
  /// calendar boundary. A calendar-month reset would give a user who signs
  /// up on the 26th only a few days of credits before their first "renewal".
  String _periodKeyFor(
    SubscriptionPlan plan,
    DateTime startedAt,
    DateTime now,
  ) {
    return 'cycle-${startedAt.year}-'
        '${startedAt.month.toString().padLeft(2, '0')}-'
        '${startedAt.day.toString().padLeft(2, '0')}';
  }

  String _appAccountTokenForUser(String userId) {
    final digest = sha1.convert(utf8.encode(userId)).bytes;
    final bytes = List<int>.from(digest.take(16));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex =
        bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-'
        '${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-'
        '${hex.substring(16, 20)}-'
        '${hex.substring(20, 32)}';
  }

  /// When this plan's credit allowance next resets, so the dialog can give a
  /// real date instead of a vague "later".
  String _renewalDateLabel(SubscriptionStatusModel status) {
    final now = DateTime.now();
    final next = DateTime(now.year, now.month + 1, 1);
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${next.day} ${months[next.month - 1]}';
  }

  Future<void> _showLimitDialog({
    required String title,
    required String message,
  }) async {
    await Get.dialog<void>(
      AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Get.back<void>(),
            child: const Text('Later'),
          ),
          FilledButton(
            onPressed: () {
              Get.back<void>();
              if (!Get.isRegistered<SubscriptionController>()) {
                Get.put<SubscriptionController>(SubscriptionController());
              }
              Get.find<SubscriptionController>().loadState();
              _analytics?.paywallViewed('out_of_credits');
              Get.to(() => const PlanDetailsView());
            },
            child: const Text('Buy membership'),
          ),
        ],
      ),
      barrierDismissible: true,
    );
  }

  @override
  void onClose() {
    _purchaseSubscription?.cancel();
    super.onClose();
  }
}
