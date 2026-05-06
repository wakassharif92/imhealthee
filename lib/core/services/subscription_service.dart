import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/models/subscription_status_model.dart';

class SubscriptionService extends GetxService {
  SubscriptionService(this._prefs);

  final SharedPreferences _prefs;

  static const _planKey = 'subscription_plan_v1';
  static const _startedAtKey = 'subscription_started_at_v1';
  static const _renewalDateKey = 'subscription_renewal_date_v1';
  static const _cancelAtKey = 'subscription_cancel_at_v1';
  static const _willCancelKey = 'subscription_will_cancel_v1';
  static const _usageMonthKey = 'subscription_usage_month_v1';
  static const _aiUsedKey = 'subscription_ai_used_v1';
  static const _imageUsedKey = 'subscription_image_used_v1';

  Future<SubscriptionStatusModel> loadStatus() async {
    await _normalizeState();
    return _readStatus();
  }

  Future<SubscriptionStatusModel> buyPlan(SubscriptionPlan plan) async {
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

    return _readStatus();
  }

  Future<SubscriptionStatusModel> cancelMembership() async {
    await _normalizeState();
    final status = _readStatus();
    if (!status.isPremium) {
      return status;
    }

    await _prefs.setBool(_willCancelKey, true);
    await _prefs.setString(_cancelAtKey, status.renewalDate.toIso8601String());
    return _readStatus();
  }

  Future<SubscriptionStatusModel> restorePurchases() async {
    await _normalizeState();
    return _readStatus();
  }

  Future<void> _normalizeState() async {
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
        await _resetToFree(now);
        return;
      }

      final nextRenewal = plan == SubscriptionPlan.yearly
          ? DateTime(renewalDate.year + 1, renewalDate.month, renewalDate.day)
          : DateTime(renewalDate.year, renewalDate.month + 1, renewalDate.day);
      await _prefs.setString(_startedAtKey, renewalDate.toIso8601String());
      await _prefs.setString(_renewalDateKey, nextRenewal.toIso8601String());
    }
  }

  Future<void> _resetToFree(DateTime now) async {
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

  SubscriptionStatusModel _readStatus() {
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
    if (value == null || value.isEmpty) {
      return null;
    }
    return DateTime.tryParse(value);
  }

  String _usageKey(DateTime value) =>
      '${value.year}-${value.month.toString().padLeft(2, '0')}';
}
