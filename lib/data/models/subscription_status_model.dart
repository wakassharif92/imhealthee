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
    required this.aiUsed,
    required this.imageUsed,
    required this.profileLimit,
    required this.willCancelAtPeriodEnd,
    this.cancelAt,
  });

  final SubscriptionPlan plan;
  final DateTime startedAt;
  final DateTime renewalDate;
  final DateTime nextRefillDate;
  final int aiUsed;
  final int imageUsed;
  final int? profileLimit;
  final bool willCancelAtPeriodEnd;
  final DateTime? cancelAt;

  bool get isPremium => plan != SubscriptionPlan.free;
  bool get isFree => plan == SubscriptionPlan.free;
  bool get isCancelled => willCancelAtPeriodEnd;

  int get aiLimit {
    switch (plan) {
      case SubscriptionPlan.free:
        return 5;
      case SubscriptionPlan.monthly:
      case SubscriptionPlan.yearly:
        return 500;
    }
  }

  int get imageLimit {
    switch (plan) {
      case SubscriptionPlan.free:
        return 3;
      case SubscriptionPlan.monthly:
      case SubscriptionPlan.yearly:
        return 100;
    }
  }

  int get remainingAi => (aiLimit - aiUsed).clamp(0, aiLimit);
  int get remainingImages => (imageLimit - imageUsed).clamp(0, imageLimit);

  String get planName {
    switch (plan) {
      case SubscriptionPlan.free:
        return 'Free';
      case SubscriptionPlan.monthly:
        return 'Premium Monthly';
      case SubscriptionPlan.yearly:
        return 'Premium Yearly';
    }
  }

  String get billingLabel {
    switch (plan) {
      case SubscriptionPlan.free:
        return 'Monthly free refill';
      case SubscriptionPlan.monthly:
        return 'Billed monthly';
      case SubscriptionPlan.yearly:
        return 'Billed yearly';
    }
  }

  String get priceLabel {
    switch (plan) {
      case SubscriptionPlan.free:
        return 'PKR 0';
      case SubscriptionPlan.monthly:
        return 'PKR 1,300';
      case SubscriptionPlan.yearly:
        return 'PKR 9,900';
    }
  }
}
