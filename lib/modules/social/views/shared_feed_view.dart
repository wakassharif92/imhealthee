import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/app_loader.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/hero_page_title.dart';
import '../../../data/models/social_feed_item.dart';
import '../controllers/social_controller.dart';
import 'connections_view.dart';
import 'your_profiles_view.dart';

class SharedFeedView extends GetView<SocialController> {
  const SharedFeedView({Key? key, this.initialTabIndex = 0}) : super(key: key);

  /// 0 = Your Profiles, 1 = Feed, 2 = People, 3 = Rank.
  final int initialTabIndex;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DefaultTabController(
      length: 4,
      initialIndex: initialTabIndex,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Obx(() {
          if (controller.isLoading.value) {
            return const AppLoader();
          }

          return SafeArea(
            child: Column(
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 20, 16, 16),
                  child: HeroPageTitle(
                    lineOne: "Let's See your",
                    lineTwoPrefix: "circle's",
                    highlightWord: 'habits',
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: colors.surface.withValues(alpha: 0.82),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: colors.outlineVariant),
                    ),
                    child: const TabBar(
                      dividerColor: Colors.transparent,
                      indicatorSize: TabBarIndicatorSize.tab,
                      labelPadding: EdgeInsets.symmetric(horizontal: 6),
                      indicator: BoxDecoration(
                        color: Color(0xFF3D5308),
                        borderRadius: BorderRadius.all(Radius.circular(999)),
                      ),
                      padding: EdgeInsets.all(4),
                      isScrollable: true,
                      tabAlignment: TabAlignment.start,
                      tabs: [
                        Tab(
                          child: SizedBox(
                            height: 52,
                            child: Padding(
                              padding: EdgeInsets.symmetric(horizontal: 14),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.diversity_3_outlined, size: 18),
                                  SizedBox(width: 8),
                                  Text('Your Profiles'),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Tab(
                          child: SizedBox(
                            height: 52,
                            child: Padding(
                              padding: EdgeInsets.symmetric(horizontal: 14),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.dynamic_feed_outlined, size: 18),
                                  SizedBox(width: 8),
                                  Text('Feed'),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Tab(
                          child: SizedBox(
                            height: 52,
                            child: Padding(
                              padding: EdgeInsets.symmetric(horizontal: 14),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.people_outline, size: 18),
                                  SizedBox(width: 8),
                                  Text('People'),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Tab(
                          child: SizedBox(
                            height: 52,
                            child: Padding(
                              padding: EdgeInsets.symmetric(horizontal: 14),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.leaderboard_outlined, size: 18),
                                  SizedBox(width: 8),
                                  Text('Rank'),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      const YourProfilesView(),
                      _Feed(controller: controller),
                      RefreshIndicator(
                        onRefresh: controller.loadSocial,
                        child: const SingleChildScrollView(
                          physics: AlwaysScrollableScrollPhysics(),
                          padding: EdgeInsets.all(16),
                          child: ConnectionsView(),
                        ),
                      ),
                      _RankView(controller: controller),
                    ],
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}

class _Feed extends StatelessWidget {
  const _Feed({required this.controller});

  final SocialController controller;

  @override
  Widget build(BuildContext context) {
    if (controller.sharedFeed.isEmpty) {
      return const EmptyState(
        title: 'No feed yet',
        message: 'Latest food logs from your connected users will appear here.',
        icon: Icons.dynamic_feed_outlined,
      );
    }

    return RefreshIndicator(
      onRefresh: controller.loadSocial,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _buildDaySections(controller.sharedFeed).length,
        separatorBuilder: (_, __) => const SizedBox(height: 22),
        itemBuilder: (_, index) {
          final section = _buildDaySections(controller.sharedFeed)[index];
          return _FeedDaySection(section: section);
        },
      ),
    );
  }

  List<_FeedDaySectionData> _buildDaySections(List<SocialFeedItem> items) {
    final groupedByDay = <DateTime, List<SocialFeedItem>>{};

    for (final item in items) {
      final createdAt = item.entry.createdAt;
      final dayKey = DateTime(createdAt.year, createdAt.month, createdAt.day);
      groupedByDay.putIfAbsent(dayKey, () => <SocialFeedItem>[]).add(item);
    }

    final sortedDays = groupedByDay.keys.toList()
      ..sort((a, b) => b.compareTo(a));

    return sortedDays.map((day) {
      final dayItems = groupedByDay[day]!.toList()
        ..sort((a, b) => b.entry.createdAt.compareTo(a.entry.createdAt));
      return _FeedDaySectionData(
        title: AppDateUtils.dayDateLabel(day),
        items: dayItems,
      );
    }).toList();
  }
}

class _FeedDaySection extends StatelessWidget {
  const _FeedDaySection({required this.section});

  final _FeedDaySectionData section;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          section.title,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
        const SizedBox(height: 12),
        ...section.items.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _FeedTile(item: item),
          ),
        ),
      ],
    );
  }
}

class _FeedTile extends StatelessWidget {
  const _FeedTile({required this.item});

  final SocialFeedItem item;

  bool get _hasImage =>
      item.entry.imageUrl != null && item.entry.imageUrl!.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final logText = item.entry.displayText;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _FeedLeadingPreview(item: item),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.profileName,
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                      ),
                    ),
                    Text(
                      AppDateUtils.shortTime(item.entry.createdAt),
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  item.userName,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 6),
                Text(
                  logText.isEmpty
                      ? (_hasImage
                          ? 'Added a photo food log'
                          : item.entry.isDrink
                              ? 'Added a drink log'
                              : 'Added a food log')
                      : logText,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        height: 1.35,
                      ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text(
                      AppDateUtils.foodLogPeriodLabel(item.entry.createdAt),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    if (_hasImage) ...[
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: colors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'Image',
                          style:
                              Theme.of(context).textTheme.labelMedium?.copyWith(
                                    color: colors.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FeedLeadingPreview extends StatelessWidget {
  const _FeedLeadingPreview({required this.item});

  final SocialFeedItem item;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final hasImage =
        item.entry.imageUrl != null && item.entry.imageUrl!.isNotEmpty;

    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(18),
      ),
      clipBehavior: Clip.antiAlias,
      child: hasImage
          ? Image.network(
              item.entry.imageUrl!,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _FeedFallbackPreview(item: item),
            )
          : _FeedFallbackPreview(item: item),
    );
  }
}

class _FeedFallbackPreview extends StatelessWidget {
  const _FeedFallbackPreview({required this.item});

  final SocialFeedItem item;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final hasImage =
        item.entry.imageUrl != null && item.entry.imageUrl!.isNotEmpty;

    return Container(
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
      child: Center(
        child: Icon(
          hasImage ? Icons.image_outlined : Icons.restaurant_menu_rounded,
          color: colors.primary,
          size: 22,
        ),
      ),
    );
  }
}

class _FeedDaySectionData {
  const _FeedDaySectionData({
    required this.title,
    required this.items,
  });

  final String title;
  final List<SocialFeedItem> items;
}

class _RankView extends StatelessWidget {
  const _RankView({required this.controller});

  final SocialController controller;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return RefreshIndicator(
      onRefresh: controller.loadRankings,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          const SizedBox(height: 16),
          Text(
            'Circle rank',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'See how your profiles and your connections compare this week.',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  height: 1.35,
                ),
          ),
          const SizedBox(height: 14),
          Obx(
            () => SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: SocialController.rankMetrics.map((metric) {
                  final selected = controller.selectedRankMetric.value == metric;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(controller.rankMetricLabel(metric)),
                      selected: selected,
                      onSelected: (_) => controller.setRankMetric(metric),
                      selectedColor: Theme.of(context).colorScheme.primary,
                      labelStyle: TextStyle(
                        color: selected
                            ? Theme.of(context).colorScheme.onPrimary
                            : Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Obx(() {
            if (!controller.isRankMetricSelfOnly(
              controller.selectedRankMetric.value,
            )) {
              return const SizedBox.shrink();
            }
            return Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                'Meal plan and routine adherence are private, so this only ranks your own profiles.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
              ),
            );
          }),
          const SizedBox(height: 10),
          Obx(() {
            if (controller.isLoadingRank.value &&
                controller.rankItems.isEmpty) {
              return const Padding(
                padding: EdgeInsets.only(top: 40),
                child: AppLoader(),
              );
            }

            if (controller.rankItems.isEmpty) {
              return const EmptyState(
                title: 'No ranks yet',
                message:
                    'Add more food logs, steps, or plans so AI can rank profiles here.',
                icon: Icons.leaderboard_outlined,
              );
            }

            return Column(
              children: controller.rankItems.asMap().entries.map((entry) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _RankCard(
                    rank: entry.key + 1,
                    item: entry.value,
                  ),
                );
              }).toList(),
            );
          }),
        ],
      ),
    );
  }
}

class _RankCard extends StatelessWidget {
  const _RankCard({
    required this.rank,
    required this.item,
  });

  final int rank;
  final SocialRankItem item;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: const Color(0xFF3D5308),
              borderRadius: BorderRadius.circular(18),
            ),
            alignment: Alignment.center,
            child: Text(
              '#$rank',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.displayName,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.contextLabel,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  item.scoreLabel,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  item.insight,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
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
