class AppConfig {
  const AppConfig._();

  static const appName = 'ImHealthee';
  static const apiBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://hozqfpuavofpprzyyigw.supabase.co',
  );
  static const supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_sekgT-7o6TXTwUVjTqZDbg_VXztywWT',
  );
  static const googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
  );
  static const googleIosClientId = String.fromEnvironment(
    'GOOGLE_IOS_CLIENT_ID',
  );
  static const foodLogsTable = 'food_logs';
  static const foodImagesBucket = 'food-images';
  static const stepLogsTable = 'step_logs';
  static const aiInsightsTable = 'ai_insights';
  static const atomAiFunctionName = 'atom-ai';
  static const hydrationWeatherFunctionName = 'hydration-weather';
  static const appUsersTable = 'app_users';
  static const socialConnectionsTable = 'social_connections';
  static const socialSharingPreferencesTable = 'social_sharing_preferences';
  static const subscriptionTable = 'subscription_memberships';
  static const subscriptionUsageTable = 'subscription_usage';
  static const subscriptionTestAccountsTable = 'subscription_test_accounts';
  static const healthMedicinesTable = 'health_medicines';
  static const healthMedicineIntakeLogsTable = 'health_medicine_intake_logs';
  static const healthVitalsTable = 'health_vitals';
  static const healthAppointmentsTable = 'health_appointments';
  static const healthRecordsTable = 'health_records';
  static const healthVitalRemindersTable = 'health_vital_reminders';
  static const healthRemindersTable = 'health_reminders';
  static const mealPlansTable = 'meal_plans';
  static const mealPlanItemLogsTable = 'meal_plan_item_logs';
  static const routinePlansTable = 'routine_plans';
  static const routineItemLogsTable = 'routine_item_logs';
  static const emotionCheckInsTable = 'emotion_check_ins';
  static const readingBooksTable = 'reading_books';
  static const readingLogsTable = 'reading_logs';
  static const authCallbackScheme = 'imhealthee';
  static const authCallbackHost = 'login-callback';
  // Live, currently-sellable pair while a promotional offer is active.
  static const monthlyOfferProductId = 'imh_monthly_offer';
  static const yearlyOfferProductId = 'imh_annual_offer';
  // Full-price pair, sold when no offer is active.
  static const monthlyOriginalProductId = 'imh_monthly_original';
  static const yearlyOriginalProductId = 'imh_annual_original';
  // Pre-offer-system product IDs — no longer sold, kept only so existing
  // subscribers who bought under these are still recognized correctly.
  static const legacyMonthlySubscriptionProductId = 'imh_family_monthly';
  static const legacyYearlySubscriptionProductId = 'imh_family_annual';
  static const appleIapSyncFunctionName = 'apple-iap-sync';
  static const appleIapWebhookFunctionName = 'apple-iap-webhook';
  static const googlePlaySyncFunctionName = 'google-play-sync';
  static const googlePlayWebhookFunctionName = 'google-play-webhook';
  static const androidPackageName = 'com.imhealthee.app';
  static const remoteConfigTable = 'app_config';
  static const androidPlayStoreUrl =
      'https://play.google.com/store/apps/details?id=$androidPackageName';
  // Fill in once the app has an App Store listing (needs the numeric
  // App Store ID, e.g. 'https://apps.apple.com/app/id0000000000').
  static const iosAppStoreUrl = '';
  static const privacyPolicyUrl = 'https://www.bitsoclock.com/privacy-policy';
  static const termsOfUseUrl =
      'https://www.apple.com/legal/internet-services/itunes/dev/stdeula/';
  static const supportUrl =
      'https://qa-agent-liart.vercel.app/support/imhealthee-6b351396-5585-4a4e-98de-8e3c8298e751';

  static String get authCallbackUrl =>
      '$authCallbackScheme://$authCallbackHost';

  static String supportUrlFor(String email) =>
      '$supportUrl?email=${Uri.encodeQueryComponent(email)}';

  static String get appleIapWebhookUrl =>
      '$supabaseUrl/functions/v1/$appleIapWebhookFunctionName';

  static String get googlePlayWebhookUrl =>
      '$supabaseUrl/functions/v1/$googlePlayWebhookFunctionName';

  static bool get hasSupabaseConfig =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
