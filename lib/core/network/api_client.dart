import '../config/app_config.dart';

class ApiClient {
  const ApiClient();

  String get baseUrl => AppConfig.apiBaseUrl;

  Future<List<Map<String, dynamic>>> getList(String path) async {
    throw UnimplementedError('Connect $path to Supabase or your backend API.');
  }

  Future<Map<String, dynamic>> post(
    String path,
    Map<String, dynamic> body,
  ) async {
    throw UnimplementedError('Connect $path to Supabase or your backend API.');
  }
}
