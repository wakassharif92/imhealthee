import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/services/session_service.dart';
import '../../../core/utils/uuid_utils.dart';
import '../../../data/models/book_reading_model.dart';
import '../../../data/repositories/book_reading_repository.dart';

class BookReadingController extends GetxController {
  final _repository = Get.find<BookReadingRepository>();
  final _session = Get.find<SessionService>();
  Worker? _profileWorker;

  final books = <ReadingBookModel>[].obs;
  final logs = <ReadingLogModel>[].obs;
  final searchResults = <BookSearchResultModel>[].obs;
  final selectedSearchResult = Rxn<BookSearchResultModel>();
  final isLoading = false.obs;
  final isSearching = false.obs;
  final isSaving = false.obs;
  final selectedReminderMode = 'Night reading'.obs;
  final selectedReminderTime = const TimeOfDay(hour: 21, minute: 0).obs;
  final intervalMinutes = 120.0.obs;

  final searchController = TextEditingController();
  final titleController = TextEditingController();
  final authorController = TextEditingController();
  final totalPagesController = TextEditingController();
  final dailyTargetController = TextEditingController(text: '5');
  final logPagesController = TextEditingController(text: '3');
  final logNoteController = TextEditingController();

  List<String> get reminderModes => const [
        'Night reading',
        'After work interval',
        'During work break',
        'Morning reading',
        'Random reading',
      ];

  @override
  void onInit() {
    super.onInit();
    _profileWorker = ever<String?>(
      _session.activeProfileId,
      (_) {
        loadBooks();
        loadRecentLogs();
      },
    );
    loadBooks();
    loadRecentLogs();
  }

  Future<void> loadBooks() async {
    final ids = _activeIds(showMessage: false);
    if (ids == null) {
      books.clear();
      return;
    }
    isLoading.value = true;
    try {
      books.assignAll(
        await _repository.getBooks(
          userId: ids.userId,
          profileId: ids.profileId,
        ),
      );
    } catch (error) {
      books.clear();
      Get.snackbar('Book Reading', '$error');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadRecentLogs() async {
    final now = DateTime.now();
    await loadLogs(
      start: now.subtract(const Duration(days: 29)),
      end: now,
      showMessage: false,
    );
  }

  Future<void> loadLogs({
    required DateTime start,
    required DateTime end,
    bool showMessage = true,
  }) async {
    final ids = _activeIds(showMessage: showMessage);
    if (ids == null) {
      logs.clear();
      return;
    }
    try {
      logs.assignAll(
        await _repository.getLogs(
          userId: ids.userId,
          profileId: ids.profileId,
          start: start,
          end: end,
        ),
      );
    } catch (error) {
      if (showMessage) {
        Get.snackbar('Book Reading', '$error');
      }
    }
  }

  Future<void> searchBooks() async {
    final query = searchController.text.trim();
    if (query.isEmpty) {
      Get.snackbar('Book Reading', 'Search a book title first.');
      return;
    }
    isSearching.value = true;
    try {
      searchResults.assignAll(await _repository.searchBooks(query));
      if (searchResults.isEmpty) {
        Get.snackbar('Book Reading', 'No books found. Add it manually.');
      }
    } catch (error) {
      Get.snackbar('Book Reading', '$error');
    } finally {
      isSearching.value = false;
    }
  }

  void selectSearchResult(BookSearchResultModel result) {
    selectedSearchResult.value = result;
    titleController.text = result.title;
    authorController.text = result.author;
    if ((result.totalPages ?? 0) > 0) {
      totalPagesController.text = '${result.totalPages}';
    }
  }

  Future<void> pickReminderTime(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: selectedReminderTime.value,
    );
    if (picked != null) {
      selectedReminderTime.value = picked;
    }
  }

  Future<void> addBook() async {
    final ids = _activeIds();
    if (ids == null) return;
    final title = titleController.text.trim();
    final totalPages = int.tryParse(totalPagesController.text.trim()) ?? 0;
    final dailyTarget = int.tryParse(dailyTargetController.text.trim()) ?? 0;
    if (title.isEmpty || totalPages <= 0 || dailyTarget <= 0) {
      Get.snackbar(
        'Book Reading',
        'Add book name, total pages, and daily pages.',
      );
      return;
    }

    isSaving.value = true;
    try {
      final time = selectedReminderTime.value;
      final saved = await _repository.addBook(
        userId: ids.userId,
        profileId: ids.profileId,
        title: title,
        author: authorController.text.trim(),
        coverUrl: selectedSearchResult.value?.coverUrl ?? '',
        totalPages: totalPages,
        dailyPageTarget: dailyTarget,
        reminderMode: selectedReminderMode.value,
        reminderHour: time.hour,
        reminderMinute: time.minute,
        intervalMinutes: intervalMinutes.value.round(),
      );
      books.insert(0, saved);
      clearDraft();
      Get.back<void>();
      Get.snackbar('Book Reading', 'Book added.');
    } catch (error) {
      Get.snackbar('Book Reading', '$error');
    } finally {
      isSaving.value = false;
    }
  }

  Future<void> logReading(ReadingBookModel book) async {
    final pages = int.tryParse(logPagesController.text.trim()) ?? 0;
    if (pages <= 0) {
      Get.snackbar('Book Reading', 'Add pages read.');
      return;
    }
    isSaving.value = true;
    try {
      final updated = await _repository.logReading(
        book: book,
        pagesRead: pages,
        note: logNoteController.text.trim(),
      );
      final index = books.indexWhere((item) => item.id == updated.id);
      if (index == -1) {
        books.insert(0, updated);
      } else {
        books[index] = updated;
      }
      books.refresh();
      logPagesController.text = '${book.dailyPageTarget}';
      logNoteController.clear();
      await loadRecentLogs();
      Get.back<void>();
      Get.snackbar('Book Reading', 'Reading logged.');
    } catch (error) {
      Get.snackbar('Book Reading', '$error');
    } finally {
      isSaving.value = false;
    }
  }

  void prepareLog(ReadingBookModel book) {
    logPagesController.text = '${book.dailyPageTarget}';
    logNoteController.clear();
  }

  void clearDraft() {
    searchController.clear();
    titleController.clear();
    authorController.clear();
    totalPagesController.clear();
    dailyTargetController.text = '5';
    selectedSearchResult.value = null;
    searchResults.clear();
    selectedReminderMode.value = 'Night reading';
    selectedReminderTime.value = const TimeOfDay(hour: 21, minute: 0);
    intervalMinutes.value = 120;
  }

  _ReadingIds? _activeIds({bool showMessage = true}) {
    final userId = _session.userId.value;
    final profileId = _session.activeProfileId.value;
    if (userId.isEmpty || profileId == null || profileId.isEmpty) {
      if (showMessage) {
        Get.snackbar('Book Reading', 'Select a profile first.');
      }
      return null;
    }
    if (!UuidUtils.isUuid(userId) || !UuidUtils.isUuid(profileId)) {
      if (showMessage) {
        Get.snackbar(
          'Book Reading',
          'Please log out and sign in again to refresh your account session.',
        );
      }
      return null;
    }
    return _ReadingIds(userId: userId, profileId: profileId);
  }

  @override
  void onClose() {
    _profileWorker?.dispose();
    searchController.dispose();
    titleController.dispose();
    authorController.dispose();
    totalPagesController.dispose();
    dailyTargetController.dispose();
    logPagesController.dispose();
    logNoteController.dispose();
    super.onClose();
  }
}

class _ReadingIds {
  const _ReadingIds({
    required this.userId,
    required this.profileId,
  });

  final String userId;
  final String profileId;
}
