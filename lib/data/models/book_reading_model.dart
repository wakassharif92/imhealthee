class BookSearchResultModel {
  const BookSearchResultModel({
    required this.key,
    required this.title,
    required this.author,
    required this.coverUrl,
    required this.totalPages,
    required this.firstPublishYear,
  });

  final String key;
  final String title;
  final String author;
  final String coverUrl;
  final int? totalPages;
  final int? firstPublishYear;

  factory BookSearchResultModel.fromOpenLibraryJson(
    Map<String, dynamic> json,
  ) {
    final coverId = json['cover_i'];
    return BookSearchResultModel(
      key: '${json['key'] ?? ''}',
      title: '${json['title'] ?? 'Untitled book'}',
      author: _firstString(json['author_name']),
      coverUrl: coverId == null
          ? ''
          : 'https://covers.openlibrary.org/b/id/$coverId-M.jpg',
      totalPages: _intFromJson(json['number_of_pages_median']),
      firstPublishYear: _intFromJson(json['first_publish_year']),
    );
  }
}

class ReadingBookModel {
  const ReadingBookModel({
    required this.id,
    required this.userId,
    required this.profileId,
    required this.title,
    required this.author,
    required this.coverUrl,
    required this.totalPages,
    required this.currentPage,
    required this.dailyPageTarget,
    required this.reminderMode,
    required this.reminderHour,
    required this.reminderMinute,
    required this.intervalMinutes,
    required this.isFinished,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String userId;
  final String profileId;
  final String title;
  final String author;
  final String coverUrl;
  final int totalPages;
  final int currentPage;
  final int dailyPageTarget;
  final String reminderMode;
  final int reminderHour;
  final int reminderMinute;
  final int intervalMinutes;
  final bool isFinished;
  final DateTime createdAt;
  final DateTime updatedAt;

  int get remainingPages => (totalPages - currentPage).clamp(0, totalPages);

  int get progressPercent {
    if (totalPages <= 0) return 0;
    return ((currentPage / totalPages) * 100).clamp(0, 100).round();
  }

  factory ReadingBookModel.fromJson(Map<String, dynamic> json) {
    return ReadingBookModel(
      id: '${json['id']}',
      userId: '${json['userId'] ?? json['user_id']}',
      profileId: '${json['profileId'] ?? json['profile_id']}',
      title: '${json['title'] ?? ''}',
      author: '${json['author'] ?? ''}',
      coverUrl: '${json['coverUrl'] ?? json['cover_url'] ?? ''}',
      totalPages: _intFromJson(json['totalPages'] ?? json['total_pages']),
      currentPage: _intFromJson(json['currentPage'] ?? json['current_page']),
      dailyPageTarget:
          _intFromJson(json['dailyPageTarget'] ?? json['daily_page_target']),
      reminderMode: '${json['reminderMode'] ?? json['reminder_mode'] ?? ''}',
      reminderHour: _intFromJson(json['reminderHour'] ?? json['reminder_hour']),
      reminderMinute:
          _intFromJson(json['reminderMinute'] ?? json['reminder_minute']),
      intervalMinutes:
          _intFromJson(json['intervalMinutes'] ?? json['interval_minutes']),
      isFinished: json['isFinished'] == true || json['is_finished'] == true,
      createdAt: DateTime.parse('${json['createdAt'] ?? json['created_at']}'),
      updatedAt: DateTime.parse('${json['updatedAt'] ?? json['updated_at']}'),
    );
  }

  Map<String, dynamic> toSupabaseJson() {
    return {
      'user_id': userId,
      'profile_id': profileId,
      'title': title,
      'author': author,
      'cover_url': coverUrl,
      'total_pages': totalPages,
      'current_page': currentPage,
      'daily_page_target': dailyPageTarget,
      'reminder_mode': reminderMode,
      'reminder_hour': reminderHour,
      'reminder_minute': reminderMinute,
      'interval_minutes': intervalMinutes,
      'is_finished': isFinished,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}

class ReadingLogModel {
  const ReadingLogModel({
    required this.id,
    required this.userId,
    required this.profileId,
    required this.bookId,
    required this.pagesRead,
    required this.readAt,
    required this.note,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final String profileId;
  final String bookId;
  final int pagesRead;
  final DateTime readAt;
  final String note;
  final DateTime createdAt;

  factory ReadingLogModel.fromJson(Map<String, dynamic> json) {
    return ReadingLogModel(
      id: '${json['id']}',
      userId: '${json['userId'] ?? json['user_id']}',
      profileId: '${json['profileId'] ?? json['profile_id']}',
      bookId: '${json['bookId'] ?? json['book_id']}',
      pagesRead: _intFromJson(json['pagesRead'] ?? json['pages_read']),
      readAt: DateTime.parse('${json['readAt'] ?? json['read_at']}'),
      note: '${json['note'] ?? ''}',
      createdAt: DateTime.parse('${json['createdAt'] ?? json['created_at']}'),
    );
  }

  Map<String, dynamic> toSupabaseJson() {
    return {
      'user_id': userId,
      'profile_id': profileId,
      'book_id': bookId,
      'pages_read': pagesRead,
      'read_at': readAt.toIso8601String(),
      'note': note,
      'created_at': createdAt.toIso8601String(),
    };
  }
}

String _firstString(dynamic value) {
  if (value is List && value.isNotEmpty) return '${value.first}';
  return '';
}

int _intFromJson(dynamic value) {
  if (value is num) return value.toInt();
  return int.tryParse('$value') ?? 0;
}
