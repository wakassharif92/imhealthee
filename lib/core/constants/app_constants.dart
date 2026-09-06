class AppConstants {
  const AppConstants._();

  static const currentUserId = 'demo-user';
  static const currentUserName = 'Wakas Sharif';
  static const currentProfileId = 'demo-profile-self';
  static const visibilityPrivate = 'private';
  static const visibilityShared = 'shared';
  static const visibilityPublic = 'public';
  static const analysisEntry = 'entry';
  static const analysisDaily = 'daily';
  static const analysisWeekly = 'weekly';
  static const analysisMonthly = 'monthly';
  static const analysisYearly = 'yearly';
  static const analysisMealPlanCheck = 'meal_plan_check';
  static const analysisDietReview = 'diet_review';
}

/// Weighted AI credit costs, shared by every feature that consumes the
/// unified subscription credit pool. Light = cheap text-only calls, standard
/// = heavier text calls, heavy = vision/image calls.
class AiCreditCost {
  const AiCreditCost._();

  static const light = 1;
  static const standard = 2;
  static const heavy = 3;
}
