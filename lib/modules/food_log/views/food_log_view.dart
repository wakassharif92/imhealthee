import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/utils/date_utils.dart';
import '../../../data/models/analysis_model.dart';
import '../../../core/widgets/app_loader.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/hero_page_title.dart';
import '../../../data/models/food_entry_model.dart';
import '../../ai/controllers/ai_controller.dart';
import '../controllers/food_controller.dart';

class FoodLogView extends GetView<FoodController> {
  const FoodLogView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Obx(() {
          if (controller.isLoading.value) return const AppLoader();
          if (controller.foodList.isEmpty) {
            return RefreshIndicator(
              onRefresh: controller.fetchFoodLogs,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: const [
                  Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: HeroPageTitle(
                      lineOne: "Let's Make your",
                      lineTwoPrefix: 'food habits',
                      highlightWord: 'Healthier',
                    ),
                  ),
                  SizedBox(height: 28),
                  EmptyState(
                    title: 'No food yet',
                    message: 'Add your first meal to build a useful timeline.',
                    icon: Icons.restaurant_menu,
                  ),
                ],
              ),
            );
          }

          final daySections = _buildDaySections(controller.foodList);
          final visibleSections = daySections
              .take(controller.visibleSectionCount.value)
              .toList();

          return RefreshIndicator(
            onRefresh: controller.fetchFoodLogs,
            child: NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                if (notification.metrics.pixels >=
                    notification.metrics.maxScrollExtent - 200) {
                  controller.loadMoreSections(daySections.length);
                }
                return false;
              },
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: visibleSections.length + 2,
                separatorBuilder: (_, __) => const SizedBox(height: 28),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return const Padding(
                      padding: EdgeInsets.only(top: 4),
                      child: HeroPageTitle(
                        lineOne: "Let's Make your",
                        lineTwoPrefix: 'food habits',
                        highlightWord: 'Healthier',
                      ),
                    );
                  }

                  if (index == visibleSections.length + 1) {
                    if (controller.isLoadingMore.value) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Center(
                          child: SizedBox(
                            width: 24,
                            height: 24,
                            child: AppLoader(),
                          ),
                        ),
                      );
                    }
                    return const SizedBox.shrink();
                  }

                  final section = visibleSections[index - 1];
                  return _FoodDaySection(
                    label: section.label,
                    entries: section.entries,
                  );
                },
              ),
            ),
          );
        }),
      ),
    );
  }

  List<_FoodDaySectionData> _buildDaySections(List<FoodEntryModel> foodList) {
    final groupedByDay = <DateTime, List<FoodEntryModel>>{};

    for (final entry in foodList) {
      final dayKey = DateTime(
        entry.createdAt.year,
        entry.createdAt.month,
        entry.createdAt.day,
      );
      groupedByDay.putIfAbsent(dayKey, () => <FoodEntryModel>[]).add(entry);
    }

    final sortedDays = groupedByDay.keys.toList()
      ..sort((a, b) => b.compareTo(a));

    return sortedDays.map((day) {
      final dayEntries = groupedByDay[day]!.toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return _FoodDaySectionData(
        label: AppDateUtils.dayDateLabel(dayEntries.first.createdAt),
        entries: dayEntries,
      );
    }).toList();
  }
}

class _FoodDaySection extends StatefulWidget {
  const _FoodDaySection({
    required this.label,
    required this.entries,
  });

  final String label;
  final List<FoodEntryModel> entries;

  @override
  State<_FoodDaySection> createState() => _FoodDaySectionState();
}

class _FoodDaySectionState extends State<_FoodDaySection> {
  late final PageController _pageController;
  double _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.84)
      ..addListener(_handleScroll);
  }

  void _handleScroll() {
    if (!_pageController.hasClients) {
      return;
    }
    setState(() {
      _currentPage = _pageController.page ?? 0;
    });
  }

  @override
  void dispose() {
    _pageController
      ..removeListener(_handleScroll)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final activeIndex =
        _currentPage.round().clamp(0, widget.entries.length - 1);
    final activeEntry = widget.entries[activeIndex];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                widget.label,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
              ),
            ),
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFF3D5308),
                borderRadius: BorderRadius.circular(999),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x443D5308),
                    blurRadius: 24,
                    offset: Offset(0, 10),
                  ),
                  BoxShadow(
                    color: Color(0x26FFFFFF),
                    blurRadius: 2,
                    offset: Offset(0, -2),
                  ),
                ],
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: () async {
                  final canUseAi = await Get.find<AIController>()
                      .canUseAi('Day insights');
                  if (!canUseAi) {
                    return;
                  }
                  if (!context.mounted) {
                    return;
                  }
                  await _showDailyInsightsSheet(
                    context: context,
                    date: activeEntry.createdAt,
                    entries: widget.entries,
                  );
                },
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.auto_awesome_outlined,
                        color: Colors.white,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        "Day Insights",
                        style:
                            Theme.of(context).textTheme.labelMedium?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 430,
          child: PageView.builder(
            controller: _pageController,
            itemCount: widget.entries.length,
            itemBuilder: (context, index) {
              return Padding(
                padding: EdgeInsets.only(
                    right: index == widget.entries.length - 1 ? 0 : 12),
                child: _FoodLogCard(entry: widget.entries[index]),
              );
            },
          ),
        ),
        if (widget.entries.length > 1) ...[
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(widget.entries.length, (index) {
              final isActive = index == activeIndex;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: isActive ? 24 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: isActive
                      ? colors.primary
                      : colors.primary.withValues(alpha: 0.24),
                  borderRadius: BorderRadius.circular(999),
                ),
              );
            }),
          ),
        ],
      ],
    );
  }
}

class _FoodLogCard extends StatelessWidget {
  const _FoodLogCard({required this.entry});

  static const _cardRadius = 34.0;

  final FoodEntryModel entry;

  bool get _hasImage => entry.imageUrl != null && entry.imageUrl!.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final description = (entry.text ?? '').trim();
    final periodLabel = AppDateUtils.foodLogPeriodLabel(entry.createdAt);
    return Card(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(_cardRadius),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  periodLabel,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const Spacer(),
                Text(
                  AppDateUtils.shortTime(entry.createdAt),
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(28),
                ),
                child: _hasImage
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(28),
                        child: Image.network(
                          entry.imageUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _CardTextPreview(
                            text: description.isEmpty
                                ? 'Image food log'
                                : description,
                          ),
                        ),
                      )
                    : _CardTextPreview(
                        text: description.isEmpty
                            ? 'Food log entry'
                            : description,
                      ),
              ),
            ),
            if (_hasImage && description.isNotEmpty) ...[
              const SizedBox(height: 18),
              Text(
                description,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      height: 1.35,
                    ),
              ),
            ],
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              decoration: BoxDecoration(
                color: colors.primary,
                borderRadius: BorderRadius.circular(999),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x443D5308),
                    blurRadius: 24,
                    offset: Offset(0, 10),
                  ),
                  BoxShadow(
                    color: Color(0x26FFFFFF),
                    blurRadius: 2,
                    offset: Offset(0, -2),
                  ),
                ],
              ),
              child: InkWell(
                onTap: () async {
                  final canUseAi = await Get.find<AIController>()
                      .canUseAi('Meal AI insights');
                  if (!canUseAi) {
                    return;
                  }
                  if (!context.mounted) {
                    return;
                  }
                  await _showFoodInsightsSheet(
                    context: context,
                    entry: entry,
                  );
                },
                borderRadius: BorderRadius.circular(999),
                child: Row(
                  children: [
                    Icon(
                      Icons.auto_awesome_outlined,
                      color: colors.onPrimary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'AI Insights',
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  color: colors.onPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                      ),
                    ),
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Icon(
                        Icons.arrow_forward_ios_rounded,
                        color: colors.primary,
                        size: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _showFoodInsightsSheet({
  required BuildContext context,
  required FoodEntryModel entry,
}) {
  final colors = Theme.of(context).colorScheme;
  final description = (entry.text ?? '').trim();
  final future = Get.find<AIController>().saveFoodInsight(entry);

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    isDismissible: false,
    enableDrag: false,
    backgroundColor: Colors.transparent,
    builder: (_) {
      return SafeArea(
        top: false,
        child: FractionallySizedBox(
          heightFactor: 0.88,
          child: Container(
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(32),
              ),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: FutureBuilder<AnalysisModel>(
                future: future,
                builder: (context, snapshot) {
                  final isLoading =
                      snapshot.connectionState == ConnectionState.waiting;

                  Widget body;
                  final error = snapshot.error;
                  if (isLoading) {
                    body = const Center(child: AppLoader());
                  } else if (error != null) {
                    body = SingleChildScrollView(
                      child: _InsightErrorState(message: '$error'),
                    );
                  } else {
                    final analysis = snapshot.data;
                    final details = analysis != null
                        ? _FoodInsightDetails.fromAnalysis(analysis)
                        : _FoodInsightDetails.fallbackForEntry(entry);
                    final badgeColor =
                        _FoodInsightDetails.badgeColorFor(details.healthLabel);

                    body = SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: badgeColor.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  details.healthLabel,
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelLarge
                                      ?.copyWith(
                                        color: badgeColor,
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          _InsightInfoRow(
                            icon: Icons.restaurant_menu_rounded,
                            title: 'You ate',
                            value: description.isEmpty
                                ? 'No description was added for this food log.'
                                : description,
                          ),
                          const SizedBox(height: 12),
                          _InsightInfoRow(
                            icon: Icons.favorite_border_rounded,
                            title: 'Healthy or not',
                            value: details.healthyOrNotReason,
                          ),
                          const SizedBox(height: 12),
                          _InsightInfoRow(
                            icon: Icons.local_fire_department_outlined,
                            title: 'Estimated calories',
                            value: details.estimatedCalories,
                          ),
                          if (details.suggestion.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            _InsightInfoRow(
                              icon: Icons.tips_and_updates_outlined,
                              title: 'Suggestion',
                              value: details.suggestion,
                            ),
                          ],
                          if (analysis != null ||
                              details.atomAiSays.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            _InsightInfoRow(
                              icon: Icons.auto_awesome_outlined,
                              title: 'Atom AI says',
                              value: details.atomAiSays.isNotEmpty
                                  ? details.atomAiSays
                                  : analysis!.result,
                            ),
                          ],
                          const SizedBox(height: 16),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: colors.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Text(
                              'These AI insights are estimated from your meal text and may not be fully accurate.',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 42,
                          height: 5,
                          decoration: BoxDecoration(
                            color: colors.outlineVariant,
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'AI Insights',
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                          ),
                          IconButton(
                            onPressed:
                                isLoading ? null : () => Get.back<void>(),
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Expanded(child: body),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      );
    },
  );
}

Future<void> _showDailyInsightsSheet({
  required BuildContext context,
  required DateTime date,
  required List<FoodEntryModel> entries,
}) {
  final colors = Theme.of(context).colorScheme;
  final preview = entries
      .map((entry) => (entry.text ?? '').trim())
      .where((text) => text.isNotEmpty)
      .take(3)
      .join(', ');
  final future = Get.find<AIController>().saveDailyInsight(date);

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    isDismissible: false,
    enableDrag: false,
    backgroundColor: Colors.transparent,
    builder: (_) {
      return SafeArea(
        top: false,
        child: FractionallySizedBox(
          heightFactor: 0.88,
          child: Container(
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(32),
              ),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: FutureBuilder<AnalysisModel>(
                future: future,
                builder: (context, snapshot) {
                  final isLoading =
                      snapshot.connectionState == ConnectionState.waiting;

                  Widget body;
                  final error = snapshot.error;
                  if (isLoading) {
                    body = const Center(child: AppLoader());
                  } else if (error != null) {
                    body = SingleChildScrollView(
                      child: _InsightErrorState(message: '$error'),
                    );
                  } else {
                    final analysis = snapshot.data;
                    final details = analysis != null
                        ? _FoodInsightDetails.fromAnalysis(analysis)
                        : _FoodInsightDetails.fallbackForDay(entries);
                    final badgeColor =
                        _FoodInsightDetails.badgeColorFor(details.healthLabel);

                    body = SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  "Today's insight",
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineSmall,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: badgeColor.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  details.healthLabel,
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelLarge
                                      ?.copyWith(
                                        color: badgeColor,
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          _InsightInfoRow(
                            icon: Icons.today_outlined,
                            title: 'Logs today',
                            value: entries.isEmpty
                                ? 'No meals logged yet.'
                                : '${entries.length} meal logs${preview.isEmpty ? '' : ': $preview'}',
                          ),
                          const SizedBox(height: 12),
                          _InsightInfoRow(
                            icon: Icons.favorite_border_rounded,
                            title: 'Healthy or not',
                            value: details.healthyOrNotReason,
                          ),
                          const SizedBox(height: 12),
                          _InsightInfoRow(
                            icon: Icons.local_fire_department_outlined,
                            title: 'Estimated calories',
                            value: details.estimatedCalories,
                          ),
                          if (details.suggestion.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            _InsightInfoRow(
                              icon: Icons.tips_and_updates_outlined,
                              title: 'Suggestion',
                              value: details.suggestion,
                            ),
                          ],
                          if (analysis != null ||
                              details.atomAiSays.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            _InsightInfoRow(
                              icon: Icons.auto_awesome_outlined,
                              title: 'Atom AI says',
                              value: details.atomAiSays.isNotEmpty
                                  ? details.atomAiSays
                                  : analysis!.result,
                            ),
                          ],
                          const SizedBox(height: 16),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: colors.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Text(
                              'These AI insights are estimated from your saved logs for this day and may not be fully accurate.',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 42,
                          height: 5,
                          decoration: BoxDecoration(
                            color: colors.outlineVariant,
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'AI Insights',
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                          ),
                          IconButton(
                            onPressed:
                                isLoading ? null : () => Get.back<void>(),
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Expanded(child: body),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _CardTextPreview extends StatelessWidget {
  const _CardTextPreview({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxHeight < 170;
        final innerPadding = compact ? 16.0 : 24.0;
        final lineSpacing = compact ? 34.0 : 42.0;
        final lineCount = (constraints.maxHeight / lineSpacing).ceil() + 2;

        return ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      const Color(0xFFFAFBF4),
                      colors.surfaceContainerHighest,
                    ],
                  ),
                ),
                child: SizedBox.expand(
                  child: Stack(
                    children: [
                      Positioned(
                        left: compact ? 24 : 32,
                        top: 0,
                        bottom: 0,
                        child: Container(
                          width: 2,
                          color: const Color(0xFFE3CACA),
                        ),
                      ),
                      ...List.generate(lineCount, (index) {
                        final top = innerPadding + 38 + (index * lineSpacing);
                        return Positioned(
                          left: 0,
                          right: 0,
                          top: top,
                          child: Container(
                            height: 1,
                            color: const Color(0xFFD6E1DA),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  innerPadding + 16,
                  innerPadding + 6,
                  innerPadding,
                  innerPadding,
                ),
                child: ClipRect(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Text(
                      text,
                      style:
                          Theme.of(context).textTheme.headlineSmall?.copyWith(
                                color: colors.onSurface,
                                fontWeight: FontWeight.w500,
                                height: compact ? 1.5 : 1.6,
                                fontSize: compact ? 20 : 22,
                              ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _FoodInsightDetails {
  const _FoodInsightDetails({
    required this.healthLabel,
    required this.healthyOrNotReason,
    required this.suggestion,
    required this.estimatedCalories,
    required this.atomAiSays,
  });

  final String healthLabel;
  final String healthyOrNotReason;
  final String suggestion;
  final String estimatedCalories;
  final String atomAiSays;

  static _FoodInsightDetails fromAnalysis(AnalysisModel analysis) {
    final details = analysis.details;
    if (details != null) {
      return _FoodInsightDetails(
        healthLabel: details.healthLabel,
        healthyOrNotReason: details.healthyOrNotReason,
        suggestion: details.suggestion,
        estimatedCalories: details.estimatedCalories,
        atomAiSays:
            details.atomAiSays.isNotEmpty ? details.atomAiSays : analysis.result,
      );
    }
    return _FoodInsightDetails(
      healthLabel: 'Balanced',
      healthyOrNotReason:
          'This insight was saved before structured AI fields were available.',
      suggestion: '',
      estimatedCalories: 'Estimated',
      atomAiSays: analysis.result,
    );
  }

  static _FoodInsightDetails fallbackForEntry(FoodEntryModel entry) {
    final estimate = _buildEstimate(
      texts: [(entry.text ?? '').trim()],
      hasImage: entry.imageUrl != null && entry.imageUrl!.isNotEmpty,
      contextLabel: 'this meal',
    );
    return _FoodInsightDetails(
      healthLabel: estimate.healthLabel,
      healthyOrNotReason: estimate.healthSummary,
      suggestion: estimate.suggestion,
      estimatedCalories: '${estimate.calorieEstimate} kcal',
      atomAiSays:
          'This is a local estimate based on the saved meal text, so calorie and quality judgments may vary.',
    );
  }

  static _FoodInsightDetails fallbackForDay(List<FoodEntryModel> entries) {
    final estimate = _buildEstimate(
      texts: entries.map((entry) => (entry.text ?? '').trim()).toList(),
      hasImage: entries.any(
        (entry) => entry.imageUrl != null && entry.imageUrl!.isNotEmpty,
      ),
      contextLabel: 'this day',
    );
    return _FoodInsightDetails(
      healthLabel: estimate.healthLabel,
      healthyOrNotReason: estimate.healthSummary,
      suggestion: estimate.suggestion,
      estimatedCalories: '${estimate.calorieEstimate} kcal',
      atomAiSays:
          'This is a local estimate based on the saved logs for the day, so calorie and quality judgments may vary.',
    );
  }

  static Color badgeColorFor(String healthLabel) {
    final label = healthLabel.toLowerCase();
    if (label.contains('unhealthy') ||
        label.contains('heavy') ||
        label.contains('heavier')) {
      return const Color(0xFFB2442E);
    }
    if (label.contains('balanced') || label.contains('mixed')) {
      return const Color(0xFF8F9D72);
    }
    return const Color(0xFF3D5308);
  }

  static _FoodEstimateSeed _buildEstimate({
    required List<String> texts,
    required bool hasImage,
    required String contextLabel,
  }) {
    final text = texts.join(' ').toLowerCase();

    const healthyKeywords = [
      'salad',
      'fruit',
      'vegetable',
      'veggie',
      'grilled',
      'boiled',
      'oats',
      'yogurt',
      'dal',
      'lentil',
      'egg',
      'chicken',
      'fish',
      'rice',
      'roti',
      'water',
      'smoothie',
    ];
    const indulgentKeywords = [
      'burger',
      'pizza',
      'fries',
      'fried',
      'cake',
      'ice cream',
      'cola',
      'soda',
      'shawarma',
      'paratha',
      'biryani',
      'dessert',
      'chips',
      'donut',
    ];

    var healthyHits = 0;
    var indulgentHits = 0;

    for (final word in healthyKeywords) {
      if (text.contains(word)) {
        healthyHits++;
      }
    }
    for (final word in indulgentKeywords) {
      if (text.contains(word)) {
        indulgentHits++;
      }
    }

    final wordCount = text
        .split(RegExp(r'\s+'))
        .where((word) => word.trim().isNotEmpty)
        .length;

    var calories =
        180 + (wordCount * 18) + (indulgentHits * 110) + (healthyHits * 35);
    if (hasImage) {
      calories += 40;
    }
    calories = calories.clamp(120, 2600);

    if (healthyHits > indulgentHits) {
      return _FoodEstimateSeed(
        calorieEstimate: calories,
        healthLabel: 'Looks healthy',
        healthSummary:
            'The foods mentioned in $contextLabel appear fairly balanced, although this is still an estimate.',
        suggestion:
            'Keep portions steady and add vegetables or water if you want the pattern to stay balanced.',
      );
    }
    if (indulgentHits > healthyHits) {
      return _FoodEstimateSeed(
        calorieEstimate: calories,
        healthLabel: 'Unhealthy',
        healthSummary:
            'The foods mentioned in $contextLabel may be heavier in oil, sugar, or refined carbs.',
        suggestion:
            'A lighter next meal with vegetables, protein, and fewer fried items could help balance things out.',
      );
    }
    return _FoodEstimateSeed(
      calorieEstimate: calories,
      healthLabel: 'Balanced',
      healthSummary:
          'The pattern in $contextLabel looks mixed or reasonably balanced from the saved text, but it is still an estimate.',
      suggestion:
          'Adding clearer portion sizes or sides next time would help make the estimate more accurate.',
    );
  }
}

class _FoodEstimateSeed {
  const _FoodEstimateSeed({
    required this.calorieEstimate,
    required this.healthLabel,
    required this.healthSummary,
    required this.suggestion,
  });

  final int calorieEstimate;
  final String healthLabel;
  final String healthSummary;
  final String suggestion;
}

class _InsightInfoRow extends StatelessWidget {
  const _InsightInfoRow({
    required this.icon,
    required this.title,
    required this.value,
  });

  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: colors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        height: 1.35,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InsightErrorState extends StatelessWidget {
  const _InsightErrorState({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(
        message,
        style: Theme.of(context).textTheme.bodyLarge,
      ),
    );
  }
}

class _FoodDaySectionData {
  const _FoodDaySectionData({
    required this.label,
    required this.entries,
  });

  final String label;
  final List<FoodEntryModel> entries;
}
