import 'dart:convert';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/app_config.dart';
import '../models/book_reading_model.dart';

class BookReadingProvider {
  BookReadingProvider({SupabaseClient? client, HttpClient? httpClient})
      : _client = client ?? Supabase.instance.client,
        _httpClient = httpClient ?? HttpClient();

  final SupabaseClient _client;
  final HttpClient _httpClient;

  Future<List<BookSearchResultModel>> searchBooks(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const <BookSearchResultModel>[];

    final uri = Uri.https('openlibrary.org', '/search.json', {
      'q': trimmed,
      'limit': '12',
      'fields':
          'key,title,author_name,cover_i,number_of_pages_median,first_publish_year',
    });
    final request = await _httpClient.getUrl(uri);
    request.headers.set(
      HttpHeaders.userAgentHeader,
      'IMHealthee book search (support@bitsoclock.com)',
    );
    final response = await request.close();
    final body = await response.transform(utf8.decoder).join();
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Book search failed. Please try again.');
    }

    final decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic>) {
      return const <BookSearchResultModel>[];
    }
    final docs = decoded['docs'];
    if (docs is! List) {
      return const <BookSearchResultModel>[];
    }
    return docs
        .whereType<Map<String, dynamic>>()
        .map(BookSearchResultModel.fromOpenLibraryJson)
        .toList();
  }

  Future<List<ReadingBookModel>> fetchBooks({
    required String userId,
    required String profileId,
  }) async {
    final response = await _client
        .from(AppConfig.readingBooksTable)
        .select()
        .eq('user_id', userId)
        .eq('profile_id', profileId)
        .order('created_at', ascending: false);
    return (response as List<dynamic>)
        .map((item) => ReadingBookModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<ReadingBookModel> addBook(ReadingBookModel book) async {
    final response = await _client
        .from(AppConfig.readingBooksTable)
        .insert(book.toSupabaseJson())
        .select()
        .single();
    return ReadingBookModel.fromJson(response);
  }

  Future<ReadingBookModel> updateBookProgress({
    required String bookId,
    required int currentPage,
    required bool isFinished,
  }) async {
    final response = await _client
        .from(AppConfig.readingBooksTable)
        .update({
          'current_page': currentPage,
          'is_finished': isFinished,
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', bookId)
        .select()
        .single();
    return ReadingBookModel.fromJson(response);
  }

  Future<List<ReadingLogModel>> fetchLogs({
    required String userId,
    required String profileId,
    required DateTime start,
    required DateTime end,
  }) async {
    final response = await _client
        .from(AppConfig.readingLogsTable)
        .select()
        .eq('user_id', userId)
        .eq('profile_id', profileId)
        .gte('read_at', start.toIso8601String())
        .lt('read_at', end.add(const Duration(days: 1)).toIso8601String())
        .order('read_at', ascending: false);
    return (response as List<dynamic>)
        .map((item) => ReadingLogModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<ReadingLogModel> addLog(ReadingLogModel log) async {
    final response = await _client
        .from(AppConfig.readingLogsTable)
        .insert(log.toSupabaseJson())
        .select()
        .single();
    return ReadingLogModel.fromJson(response);
  }
}
