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
  static const appUsersTable = 'app_users';
  static const socialConnectionsTable = 'social_connections';
  static const subscriptionTable = 'subscription_memberships';
  static const subscriptionUsageTable = 'subscription_usage';
  static const authCallbackScheme = 'imhealthee';
  static const authCallbackHost = 'login-callback';
  static const monthlySubscriptionProductId = 'imh_1m';
  static const yearlySubscriptionProductId = 'imh_12m';
  static const appleIapSyncFunctionName = 'apple-iap-sync';
  static const appleIapWebhookFunctionName = 'apple-iap-webhook';
  static const privacyPolicyUrl = 'https://www.bitsoclock.com/privacy-policy';
  static const termsOfUseUrl =
      'https://www.apple.com/legal/internet-services/itunes/dev/stdeula/';

  static String get authCallbackUrl =>
      '$authCallbackScheme://$authCallbackHost';

  static String get appleIapWebhookUrl =>
      '$supabaseUrl/functions/v1/$appleIapWebhookFunctionName';

  static bool get hasSupabaseConfig =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
