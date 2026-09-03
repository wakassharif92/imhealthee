enum SubscriptionPlan {
  free,
  monthly,
  yearly,
}

class SubscriptionStatusModel {
  const SubscriptionStatusModel({
    required this.plan,
    required this.startedAt,
    required this.renewalDate,
    required this.nextRefillDate,
    required this.creditsUsed,
    required this.profileLimit,
    required this.willCancelAtPeriodEnd,
    this.creditLimitOverride,
    this.cancelAt,
  });

  final SubscriptionPlan plan;
  final DateTime startedAt;
  final DateTime renewalDate;
  final DateTime nextRefillDate;
  final int creditsUsed;
  final int? profileLimit;
  final bool willCancelAtPeriodEnd;
  final int? creditLimitOverride;
  final DateTime? cancelAt;

  bool get isPremium => plan != SubscriptionPlan.free;
  bool get isFree => plan == SubscriptionPlan.free;
  bool get isCancelled => willCancelAtPeriodEnd;

  int get creditLimit {
    final override = creditLimitOverride;
    if (override != null) {
      return override;
    }
    switch (plan) {
      case SubscriptionPlan.free:
        return 30;
      case SubscriptionPlan.monthly:
        return 600;
      case SubscriptionPlan.yearly:
        return 800;
    }
  }

  int get remainingCredits =>
      (creditLimit - creditsUsed).clamp(0, creditLimit);

  String get planName {
    switch (plan) {
      case SubscriptionPlan.free:
        return 'Free';
      case SubscriptionPlan.monthly:
        return 'Family Monthly';
      case SubscriptionPlan.yearly:
        return 'Family Annual';
    }
  }

  String get billingLabel {
    switch (plan) {
      case SubscriptionPlan.free:
        return 'Monthly free refill';
      case SubscriptionPlan.monthly:
        return 'Billed monthly';
      case SubscriptionPlan.yearly:
        return 'Billed annually';
    }
  }

  String get priceLabel {
    switch (plan) {
      case SubscriptionPlan.free:
        return 'PKR 0';
      case SubscriptionPlan.monthly:
        return 'PKR 299 / \$2.99';
      case SubscriptionPlan.yearly:
        return 'PKR 2,999 / \$24.99';
    }
  }
}
