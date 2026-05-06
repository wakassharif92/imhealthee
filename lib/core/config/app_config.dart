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
  static const stepLogsTable = 'step_logs';
  static const aiInsightsTable = 'ai_insights';
  static const atomAiFunctionName = 'atom-ai';
  static const appUsersTable = 'app_users';
  static const socialConnectionsTable = 'social_connections';
  static const authCallbackScheme = 'imhealthee';
  static const authCallbackHost = 'login-callback';

  static String get authCallbackUrl =>
      '$authCallbackScheme://$authCallbackHost';

  static bool get hasSupabaseConfig =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
