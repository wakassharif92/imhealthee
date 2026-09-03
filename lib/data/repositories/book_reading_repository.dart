import '../models/book_reading_model.dart';
import '../providers/book_reading_provider.dart';

class BookReadingRepository {
  BookReadingRepository(this._provider);

  final BookReadingProvider _provider;

  Future<List<BookSearchResultModel>> searchBooks(String query) {
    return _provider.searchBooks(query);
  }

  Future<List<ReadingBookModel>> getBooks({
    required String userId,
    required String profileId,
  }) {
    return _provider.fetchBooks(userId: userId, profileId: profileId);
  }

  Future<ReadingBookModel> addBook({
    required String userId,
    required String profileId,
    required String title,
    required String author,
    required String coverUrl,
    required int totalPages,
    required int dailyPageTarget,
    required String reminderMode,
    required int reminderHour,
    required int reminderMinute,
    required int intervalMinutes,
  }) {
    final now = DateTime.now();
    return _provider.addBook(
      ReadingBookModel(
        id: '',
        userId: userId,
        profileId: profileId,
        title: title,
        author: author,
        coverUrl: coverUrl,
        totalPages: totalPages,
        currentPage: 0,
        dailyPageTarget: dailyPageTarget,
        reminderMode: reminderMode,
        reminderHour: reminderHour,
        reminderMinute: reminderMinute,
        intervalMinutes: intervalMinutes,
        isFinished: false,
        createdAt: now,
        updatedAt: now,
      ),
    );
  }

  Future<ReadingBookModel> logReading({
    required ReadingBookModel book,
    required int pagesRead,
    required String note,
  }) async {
    final safePages = pagesRead <= 0 ? 1 : pagesRead;
    final nextPage = (book.currentPage + safePages).clamp(0, book.totalPages);
    await _provider.addLog(
      ReadingLogModel(
        id: '',
        userId: book.userId,
        profileId: book.profileId,
        bookId: book.id,
        pagesRead: safePages,
        readAt: DateTime.now(),
        note: note,
        createdAt: DateTime.now(),
      ),
    );
    return _provider.updateBookProgress(
      bookId: book.id,
      currentPage: nextPage,
      isFinished: nextPage >= book.totalPages,
    );
  }

  Future<List<ReadingLogModel>> getLogs({
    required String userId,
    required String profileId,
    required DateTime start,
    required DateTime end,
  }) {
    return _provider.fetchLogs(
      userId: userId,
      profileId: profileId,
      start: start,
      end: end,
    );
  }
}
