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
    this.errorMessage,
    this.notFoundIds = const [],
  });

  final bool storeAvailable;
  final bool monthlyAvailable;
  final bool yearlyAvailable;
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
  static const _usageMonthKey = 'subscription_usage_month_v1';
  static const _aiUsedKey = 'subscription_ai_used_v1';
  static const _imageUsedKey = 'subscription_image_used_v1';

  final currentStatus = Rxn<SubscriptionStatusModel>();

  StreamSubscription<List<PurchaseDetails>>? _purchaseSubscription;
  final Map<String, Completer<SubscriptionStatusModel>> _purchaseCompleters = {};
  Completer<SubscriptionStatusModel>? _restoreCompleter;
  bool _storeInitialized = false;
  bool _storeAvailable = false;
  final Map<String, ProductDetails> _products = {};

  SessionService get _session => Get.find<SessionService>();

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
    if (!Platform.isIOS) {
      throw Exception('Apple memberships are currently available on iPhone only.');
    }
    await _ensureStoreInitialized();
    if (!_storeAvailable) {
      throw Exception('App Store purchases are not available right now.');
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
      throw Exception('Could not start the App Store purchase flow.');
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
    if (!Platform.isIOS) {
      throw Exception('Apple membership restore is available on iPhone only.');
    }
    await _ensureStoreInitialized();
    if (!_storeAvailable) {
      throw Exception('App Store purchases are not available right now.');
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
    if (!Platform.isIOS) {
      return const StoreProductsStatus(
        storeAvailable: false,
        monthlyAvailable: false,
        yearlyAvailable: false,
        errorMessage: 'App Store memberships are available on Apple devices only.',
      );
    }

    await _ensureStoreInitialized();
    if (!_storeAvailable) {
      return const StoreProductsStatus(
        storeAvailable: false,
        monthlyAvailable: false,
        yearlyAvailable: false,
        errorMessage: 'App Store purchases are not available right now.',
      );
    }

    final response = await _inAppPurchase.queryProductDetails({
      AppConfig.monthlySubscriptionProductId,
      AppConfig.yearlySubscriptionProductId,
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

    return StoreProductsStatus(
      storeAvailable: true,
      monthlyAvailable: _products.containsKey(
        AppConfig.monthlySubscriptionProductId,
      ),
      yearlyAvailable: _products.containsKey(
        AppConfig.yearlySubscriptionProductId,
      ),
      notFoundIds: response.notFoundIDs,
      errorMessage: response.notFoundIDs.isNotEmpty
          ? 'The App Store could not load: ${response.notFoundIDs.join(', ')}.'
          : null,
    );
  }

  Future<SubscriptionStatusModel> cancelMembership() async {
    if (!Platform.isIOS) {
      throw Exception('Membership management is available on iPhone only.');
    }
    final opened = await launchUrl(
      Uri.parse('https://apps.apple.com/account/subscriptions'),
      mode: LaunchMode.externalApplication,
    );
    if (!opened) {
      throw Exception('Could not open App Store subscription settings.');
    }
    return loadStatus();
  }

  Future<bool> canUseAi({
    String featureName = 'AI insights',
    bool showDialog = true,
  }) async {
    final status = await loadStatus();
    if (status.remainingAi > 0) {
      return true;
    }
    if (showDialog) {
      await _showLimitDialog(
        title: '$featureName limit reached',
        message:
            'Your ${status.planName} plan has no AI insights left right now. Upgrade to keep using Atom AI.',
      );
    }
    return false;
  }

  Future<void> consumeAi() async {
    final status = await loadStatus();
    await _incrementUsage(
      aiUsed: status.aiUsed + 1,
      imageUsed: status.imageUsed,
    );
  }

  Future<bool> canUseImageScan({
    bool showDialog = true,
  }) async {
    final status = await loadStatus();
    if (status.remainingImages > 0) {
      return true;
    }
    if (showDialog) {
      await _showLimitDialog(
        title: 'Food image scan limit reached',
        message:
            'Your ${status.planName} plan has no food image scans left right now. Upgrade to keep scanning meals.',
      );
    }
    return false;
  }

  Future<void> consumeImageScan() async {
    final status = await loadStatus();
    await _incrementUsage(
      aiUsed: status.aiUsed,
      imageUsed: status.imageUsed + 1,
    );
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
          'Free membership includes 1 profile. Upgrade to add more family profiles.',
    );
    return false;
  }

  Future<void> _incrementUsage({
    required int aiUsed,
    required int imageUsed,
  }) async {
    final now = DateTime.now();
    final periodKey = _usageKey(now);

    await _prefs.setString(_usageMonthKey, periodKey);
    await _prefs.setInt(_aiUsedKey, aiUsed);
    await _prefs.setInt(_imageUsedKey, imageUsed);

    final userId = _session.userId.value;
    if (userId.isNotEmpty) {
      try {
        await _client.from(AppConfig.subscriptionUsageTable).upsert(
          {
            'user_id': userId,
            'period_key': periodKey,
            'ai_used': aiUsed,
            'image_used': imageUsed,
          },
          onConflict: 'user_id,period_key',
        );
      } catch (_) {
        // Keep usage functional even when remote sync is temporarily unavailable.
      }
    }

    currentStatus.value = _readLocalStatus();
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
              Exception('The App Store purchase stream failed.'),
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
      throw Exception('The App Store could not load: $missing.');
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
            purchase.error?.message ?? 'The App Store purchase failed.',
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
        AppConfig.appleIapSyncFunctionName,
        body: {
          'user_id': userId,
          'app_account_token': _appAccountTokenForUser(userId),
          'product_id': purchase.productID,
          'purchase_id': purchase.purchaseID,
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

    final usage = await _client
        .from(AppConfig.subscriptionUsageTable)
        .select()
        .eq('user_id', userId)
        .eq('period_key', _usageKey(DateTime.now()))
        .maybeSingle();

    if (membership == null) {
      final local = _readLocalStatus();
      final remote = SubscriptionStatusModel(
        plan: SubscriptionPlan.free,
        startedAt: local.startedAt,
        renewalDate: local.renewalDate,
        nextRefillDate: local.nextRefillDate,
        aiUsed: (usage?['ai_used'] as num?)?.toInt() ?? local.aiUsed,
        imageUsed: (usage?['image_used'] as num?)?.toInt() ?? local.imageUsed,
        profileLimit: 1,
        willCancelAtPeriodEnd: false,
      );
      return remote;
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

    final effectivePlan =
        hasPremiumAccess ? plan : SubscriptionPlan.free;
    final nextRefillDate = effectivePlan == SubscriptionPlan.free
        ? DateTime(DateTime.now().year, DateTime.now().month + 1, 1)
        : renewalDate;

    return SubscriptionStatusModel(
      plan: effectivePlan,
      startedAt: startedAt,
      renewalDate: renewalDate,
      nextRefillDate: nextRefillDate,
      aiUsed: (usage?['ai_used'] as num?)?.toInt() ?? 0,
      imageUsed: (usage?['image_used'] as num?)?.toInt() ?? 0,
      profileLimit: effectivePlan == SubscriptionPlan.free ? 1 : null,
      willCancelAtPeriodEnd:
          membership['will_cancel_at_period_end'] as bool? ?? false,
      cancelAt: _dateFromString('${membership['cancel_at'] ?? ''}'),
    );
  }

  Future<void> _cacheStatus(SubscriptionStatusModel status) async {
    await _prefs.setString(_planKey, status.plan.name);
    await _prefs.setString(_startedAtKey, status.startedAt.toIso8601String());
    await _prefs.setString(_renewalDateKey, status.renewalDate.toIso8601String());
    await _prefs.setString(_usageMonthKey, _usageKey(DateTime.now()));
    await _prefs.setInt(_aiUsedKey, status.aiUsed);
    await _prefs.setInt(_imageUsedKey, status.imageUsed);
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
    await _prefs.setString(_usageMonthKey, _usageKey(normalizedNow));
    await _prefs.setInt(_aiUsedKey, 0);
    await _prefs.setInt(_imageUsedKey, 0);

    return _readLocalStatus();
  }

  Future<void> _normalizeLocalState() async {
    final now = DateTime.now();
    final currentUsageKey = _usageKey(now);
    final storedUsageKey = _prefs.getString(_usageMonthKey);

    if (storedUsageKey != currentUsageKey) {
      await _prefs.setString(_usageMonthKey, currentUsageKey);
      await _prefs.setInt(_aiUsedKey, 0);
      await _prefs.setInt(_imageUsedKey, 0);
    }

    final plan = _planFromString(_prefs.getString(_planKey));
    final renewalDate = _dateFromString(_prefs.getString(_renewalDateKey));
    final cancelAt = _dateFromString(_prefs.getString(_cancelAtKey));
    final willCancelAtPeriodEnd = _prefs.getBool(_willCancelKey) ?? false;

    if (plan != SubscriptionPlan.free &&
        renewalDate != null &&
        !now.isBefore(renewalDate)) {
      if (willCancelAtPeriodEnd || cancelAt != null) {
        await _resetLocalToFree(now);
        return;
      }

      final nextRenewal = plan == SubscriptionPlan.yearly
          ? DateTime(renewalDate.year + 1, renewalDate.month, renewalDate.day)
          : DateTime(renewalDate.year, renewalDate.month + 1, renewalDate.day);
      await _prefs.setString(_startedAtKey, renewalDate.toIso8601String());
      await _prefs.setString(_renewalDateKey, nextRenewal.toIso8601String());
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
    await _prefs.setString(_usageMonthKey, _usageKey(normalizedNow));
    await _prefs.setInt(_aiUsedKey, 0);
    await _prefs.setInt(_imageUsedKey, 0);
  }

  SubscriptionStatusModel _readLocalStatus() {
    final now = DateTime.now();
    final normalizedNow = DateTime(now.year, now.month, now.day);
    final plan = _planFromString(_prefs.getString(_planKey));
    final startedAt =
        _dateFromString(_prefs.getString(_startedAtKey)) ?? normalizedNow;
    final renewalDate =
        _dateFromString(_prefs.getString(_renewalDateKey)) ??
            DateTime(
              normalizedNow.year,
              normalizedNow.month + 1,
              normalizedNow.day,
            );

    final nextRefillDate = DateTime(
      normalizedNow.year,
      normalizedNow.month + 1,
      1,
    );

    return SubscriptionStatusModel(
      plan: plan,
      startedAt: startedAt,
      renewalDate: renewalDate,
      nextRefillDate: nextRefillDate,
      aiUsed: _prefs.getInt(_aiUsedKey) ?? 0,
      imageUsed: _prefs.getInt(_imageUsedKey) ?? 0,
      profileLimit: plan == SubscriptionPlan.free ? 1 : null,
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
    if (productId == AppConfig.monthlySubscriptionProductId) {
      return SubscriptionPlan.monthly;
    }
    if (productId == AppConfig.yearlySubscriptionProductId) {
      return SubscriptionPlan.yearly;
    }
    return SubscriptionPlan.free;
  }

  String _productIdForPlan(SubscriptionPlan plan) {
    switch (plan) {
      case SubscriptionPlan.monthly:
        return AppConfig.monthlySubscriptionProductId;
      case SubscriptionPlan.yearly:
        return AppConfig.yearlySubscriptionProductId;
      case SubscriptionPlan.free:
        throw Exception('Free plan does not have an App Store product.');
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

  String _usageKey(DateTime value) =>
      '${value.year}-${value.month.toString().padLeft(2, '0')}';

  String _appAccountTokenForUser(String userId) {
    final digest = sha1.convert(utf8.encode(userId)).bytes;
    final bytes = List<int>.from(digest.take(16));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-'
        '${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-'
        '${hex.substring(16, 20)}-'
        '${hex.substring(20, 32)}';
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
