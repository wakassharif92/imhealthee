import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/widgets/app_gradient_background.dart';
import '../../../core/widgets/app_loader.dart';
import '../../../core/widgets/hero_page_title.dart';
import '../../../data/models/book_reading_model.dart';
import '../controllers/book_reading_controller.dart';

class BookReadingView extends GetView<BookReadingController> {
  const BookReadingView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AppGradientBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
            children: [
              Row(
                children: [
                  Material(
                    color: const Color(0xFF3D5308),
                    borderRadius: BorderRadius.circular(999),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: Get.back,
                      child: const Padding(
                        padding: EdgeInsets.all(12),
                        child: Icon(
                          Icons.arrow_back_ios_new_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                    ),
                  ),
                  const Spacer(),
                  FilledButton.icon(
                    onPressed: () {
                      controller.clearDraft();
                      _showAddBookSheet(context, controller);
                    },
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Add book'),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              const HeroPageTitle(
                lineOne: 'Read your',
                lineTwoPrefix: 'daily',
                highlightWord: 'Pages',
              ),
              const SizedBox(height: 18),
              Obx(
                () => controller.isLoading.value
                    ? const AppLoader()
                    : controller.books.isEmpty
                        ? const _EmptyBooksCard()
                        : Column(
                            children: controller.books
                                .map(
                                  (book) => _ReadingBookCard(
                                    book: book,
                                    controller: controller,
                                  ),
                                )
                                .toList(),
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyBooksCard extends StatelessWidget {
  const _EmptyBooksCard();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        children: [
          Icon(Icons.menu_book_outlined, color: colors.primary, size: 38),
          const SizedBox(height: 10),
          Text(
            'No books yet',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Search a book or add a custom one, then track daily pages.',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _ReadingBookCard extends StatelessWidget {
  const _ReadingBookCard({
    required this.book,
    required this.controller,
  });

  final ReadingBookModel book;
  final BookReadingController controller;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surface.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _BookCover(book: book),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      book.title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                    if (book.author.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(book.author),
                    ],
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: book.totalPages <= 0
                          ? 0
                          : book.currentPage / book.totalPages,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${book.currentPage}/${book.totalPages} pages · ${book.progressPercent}%',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _reminderLabel(book),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: book.isFinished
                  ? null
                  : () {
                      controller.prepareLog(book);
                      _showLogReadingSheet(context, controller, book);
                    },
              icon: const Icon(Icons.edit_note_rounded),
              label: Text(book.isFinished ? 'Finished' : 'Log pages'),
            ),
          ),
        ],
      ),
    );
  }
}

class _BookCover extends StatelessWidget {
  const _BookCover({required this.book});

  final ReadingBookModel book;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 58,
        height: 86,
        color: colors.surfaceContainerHighest,
        child: book.coverUrl.isEmpty
            ? Icon(Icons.menu_book_outlined, color: colors.primary)
            : Image.network(
                book.coverUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) =>
                    Icon(Icons.menu_book_outlined, color: colors.primary),
              ),
      ),
    );
  }
}

void _showAddBookSheet(
  BuildContext context,
  BookReadingController controller,
) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _AddBookSheet(controller: controller),
  );
}

class _AddBookSheet extends StatelessWidget {
  const _AddBookSheet({required this.controller});

  final BookReadingController controller;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: FractionallySizedBox(
        heightFactor: 0.92,
        child: Container(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            border: Border.all(color: colors.outlineVariant),
          ),
          child: SafeArea(
            top: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 22),
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 5,
                    decoration: BoxDecoration(
                      color: colors.outlineVariant,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Add reading book',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: controller.searchController,
                        decoration: const InputDecoration(
                          labelText: 'Search book',
                          hintText: 'Atomic Habits, Quran, biology...',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Obx(
                      () => IconButton.filled(
                        onPressed: controller.isSearching.value
                            ? null
                            : controller.searchBooks,
                        icon: controller.isSearching.value
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.search_rounded),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Obx(
                  () => Column(
                    children: controller.searchResults
                        .map(
                          (result) => _BookSearchTile(
                            result: result,
                            selected:
                                controller.selectedSearchResult.value?.key ==
                                    result.key,
                            onTap: () => controller.selectSearchResult(result),
                          ),
                        )
                        .toList(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: controller.titleController,
                  decoration: const InputDecoration(
                    labelText: 'Book name',
                    hintText: 'Enter custom name if search is not available',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: controller.authorController,
                  decoration: const InputDecoration(labelText: 'Author'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: controller.totalPagesController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Total pages',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: controller.dailyTargetController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Daily pages',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Obx(
                  () => DropdownButtonFormField<String>(
                    initialValue: controller.selectedReminderMode.value,
                    decoration:
                        const InputDecoration(labelText: 'Reminder style'),
                    items: controller.reminderModes
                        .map(
                          (item) =>
                              DropdownMenuItem(value: item, child: Text(item)),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        controller.selectedReminderMode.value = value;
                      }
                    },
                  ),
                ),
                const SizedBox(height: 12),
                Obx(
                  () => TextButton.icon(
                    onPressed: () => controller.pickReminderTime(context),
                    icon: const Icon(Icons.schedule_outlined),
                    label: Text(
                      'Reminder time ${controller.selectedReminderTime.value.format(context)}',
                    ),
                  ),
                ),
                Obx(
                  () => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Interval: ${controller.intervalMinutes.value.round()} minutes',
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                      Slider(
                        value: controller.intervalMinutes.value,
                        min: 30,
                        max: 240,
                        divisions: 7,
                        label:
                            '${controller.intervalMinutes.value.round()} min',
                        onChanged: (value) =>
                            controller.intervalMinutes.value = value,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Obx(
                  () => SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed:
                          controller.isSaving.value ? null : controller.addBook,
                      child: Text(
                        controller.isSaving.value ? 'Saving...' : 'Save book',
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BookSearchTile extends StatelessWidget {
  const _BookSearchTile({
    required this.result,
    required this.selected,
    required this.onTap,
  });

  final BookSearchResultModel result;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        selected ? Icons.check_circle_rounded : Icons.menu_book_outlined,
        color: colors.primary,
      ),
      title: Text(result.title),
      subtitle: Text(
        [
          if (result.author.isNotEmpty) result.author,
          if ((result.totalPages ?? 0) > 0) '${result.totalPages} pages',
        ].join(' · '),
      ),
      onTap: onTap,
    );
  }
}

void _showLogReadingSheet(
  BuildContext context,
  BookReadingController controller,
  ReadingBookModel book,
) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _LogReadingSheet(controller: controller, book: book),
  );
}

class _LogReadingSheet extends StatelessWidget {
  const _LogReadingSheet({
    required this.controller,
    required this.book,
  });

  final BookReadingController controller;
  final ReadingBookModel book;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 22),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          border: Border.all(color: colors.outlineVariant),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 5,
                  decoration: BoxDecoration(
                    color: colors.outlineVariant,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(book.title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              TextField(
                controller: controller.logPagesController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Pages read'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller.logNoteController,
                decoration: const InputDecoration(
                  labelText: 'Note',
                  hintText: 'Random reading, night reading, work break...',
                ),
              ),
              const SizedBox(height: 14),
              Obx(
                () => SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: controller.isSaving.value
                        ? null
                        : () => controller.logReading(book),
                    child: Text(
                      controller.isSaving.value ? 'Saving...' : 'Save pages',
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _reminderLabel(ReadingBookModel book) {
  final hour = book.reminderHour.toString().padLeft(2, '0');
  final minute = book.reminderMinute.toString().padLeft(2, '0');
  if (book.reminderMode.contains('interval') ||
      book.reminderMode.contains('break')) {
    return '${book.dailyPageTarget} pages daily · every ${book.intervalMinutes} min · $hour:$minute';
  }
  return '${book.dailyPageTarget} pages daily · ${book.reminderMode} · $hour:$minute';
}
