import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/app_loader.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../data/models/account_profile_model.dart';
import '../../../data/models/food_entry_model.dart';
import '../../../data/models/health_hub_models.dart';
import '../../../data/models/nutrition_totals_model.dart';
import '../controllers/profile_dashboard_controller.dart';
import '../controllers/social_controller.dart';

const _brandColor = Color(0xFF3D5308);

class YourProfilesView extends GetView<ProfileDashboardController> {
  const YourProfilesView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final selected = controller.selectedProfile.value;
      if (selected == null) {
        return _ProfileListView(controller: controller);
      }
      return _ProfileDetailView(
        key: ValueKey('detail-${selected.id}'),
        controller: controller,
        profile: selected,
      );
    });
  }
}

class _ProfileListView extends StatelessWidget {
  const _ProfileListView({required this.controller});

  final ProfileDashboardController controller;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: controller.loadProfiles,
      child: Obx(() {
        if (controller.isLoadingProfiles.value && controller.profiles.isEmpty) {
          return const AppLoader();
        }
        if (controller.profiles.isEmpty) {
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: const [
              SizedBox(height: 60),
              EmptyState(
                title: 'No profiles yet',
                message: 'Add a profile to see its data here.',
                icon: Icons.diversity_3_outlined,
              ),
            ],
          );
        }

        final summaries = controller.profileSummaries;
        final summaryByProfileId = {
          for (final summary in summaries) summary.profile.id: summary,
        };
        // Once summaries are ready, show profiles ranked by how well they're
        // doing this week; otherwise fall back to the plain profile order.
        final orderedProfiles = summaries.isNotEmpty
            ? summaries.map((summary) => summary.profile).toList()
            : controller.profiles.toList();

        return ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              summaries.isNotEmpty
                  ? "Ranked by this week's overall activity — steps, water, nutrition, and plan adherence."
                  : 'Tap a profile to see its food log, nutrition, medicines, steps, water, and plans.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (controller.isLoadingSummaries.value && summaries.isEmpty) ...[
              const SizedBox(height: 10),
              const LinearProgressIndicator(minHeight: 2),
            ],
            const SizedBox(height: 16),
            ...orderedProfiles.asMap().entries.map((entry) {
              final profile = entry.value;
              final summary = summaryByProfileId[profile.id];
              final rank = summary == null ? null : entry.key + 1;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _RankedProfileCard(
                  rank: rank,
                  profile: profile,
                  summary: summary,
                  onTap: () => controller.openProfile(profile),
                ),
              );
            }),
          ],
        );
      }),
    );
  }
}

class _RankedProfileCard extends StatelessWidget {
  const _RankedProfileCard({
    required this.rank,
    required this.profile,
    required this.summary,
    required this.onTap,
  });

  final int? rank;
  final AccountProfileModel profile;
  final ProfileSummary? summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surface.withValues(alpha: 0.9),
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: colors.outlineVariant),
          ),
          child: Row(
            children: [
              if (rank != null)
                _RankBadge(rank: rank!)
              else
                CircleAvatar(
                  radius: 22,
                  backgroundColor: _brandColor,
                  child: Text(
                    profile.name.isEmpty ? '?' : profile.name[0].toUpperCase(),
                    style: const TextStyle(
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
                      profile.name,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      profile.relationship,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                    ),
                    if (summary != null) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(
                            Icons.directions_walk_rounded,
                            size: 14,
                            color: colors.onSurfaceVariant,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            '${summary!.weeklySteps}',
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                          const SizedBox(width: 10),
                          Icon(
                            Icons.water_drop_outlined,
                            size: 14,
                            color: colors.onSurfaceVariant,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            _amountLabel(summary!.weeklyWaterMl),
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: colors.primary),
            ],
          ),
        ),
      ),
    );
  }

  String _amountLabel(int amountMl) {
    if (amountMl >= 1000) {
      return '${(amountMl / 1000).toStringAsFixed(1)} L';
    }
    return '$amountMl ml';
  }
}

class _RankBadge extends StatelessWidget {
  const _RankBadge({required this.rank, this.size = 44});

  final int rank;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: _brandColor,
        borderRadius: BorderRadius.circular(16),
      ),
      alignment: Alignment.center,
      child: Text(
        '#$rank',
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: size > 36 ? 15 : 12,
        ),
      ),
    );
  }
}

class _ProfileDetailView extends StatelessWidget {
  const _ProfileDetailView({
    super.key,
    required this.controller,
    required this.profile,
  });

  final ProfileDashboardController controller;
  final AccountProfileModel profile;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Row(
            children: [
              IconButton(
                onPressed: controller.closeProfile,
                icon: const Icon(Icons.arrow_back_rounded),
              ),
              CircleAvatar(
                radius: 18,
                backgroundColor: _brandColor,
                child: Text(
                  profile.name.isEmpty ? '?' : profile.name[0].toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.name,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    Text(
                      profile.relationship,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Obx(() {
            // Only the very first load blocks the whole screen. Later
            // refreshes (pull-to-refresh) keep the same widget tree alive —
            // swapping to a different widget here would tear down and
            // recreate every section's state (including "Your rank"),
            // which is why it used to appear to "reload" on every scroll.
            if (!controller.hasLoadedDetailOnce.value) {
              return const AppLoader();
            }
            return RefreshIndicator(
              onRefresh: () => controller.loadProfileDetail(profile),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                children: [
                  if (controller.isLoadingDetail.value)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 10),
                      child: LinearProgressIndicator(minHeight: 2),
                    ),
                  _SectionCard(
                    title: 'Your rank',
                    icon: Icons.leaderboard_outlined,
                    child: _YourRankSection(
                      key: ValueKey('rank-${profile.id}'),
                      profile: profile,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _SectionCard(
                    title: 'Nutrition',
                    icon: Icons.local_fire_department_outlined,
                    child: _NutritionSection(controller: controller),
                  ),
                  const SizedBox(height: 14),
                  _SectionCard(
                    title: 'Water',
                    icon: Icons.water_drop_outlined,
                    child: _WaterSection(controller: controller),
                  ),
                  const SizedBox(height: 14),
                  _SectionCard(
                    title: 'Steps',
                    icon: Icons.directions_walk_rounded,
                    child: _StepsSection(controller: controller),
                  ),
                  const SizedBox(height: 14),
                  _SectionCard(
                    title: 'Medicines',
                    icon: Icons.medication_outlined,
                    child: _MedicinesSection(controller: controller),
                  ),
                  const SizedBox(height: 14),
                  _SectionCard(
                    title: 'Meal plan',
                    icon: Icons.restaurant_menu_rounded,
                    child: _MealPlanSection(controller: controller),
                  ),
                  const SizedBox(height: 14),
                  _SectionCard(
                    title: 'Routine plan',
                    icon: Icons.event_repeat_rounded,
                    child: _RoutinePlanSection(controller: controller),
                  ),
                  const SizedBox(height: 14),
                  _SectionCard(
                    title: 'Food log',
                    icon: Icons.dynamic_feed_outlined,
                    child: _FoodLogSection(controller: controller),
                  ),
                ],
              ),
            );
          }),
        ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
  });

  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: colors.primary),
              const SizedBox(width: 8),
              Text(
                title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _EmptySectionNote extends StatelessWidget {
  const _EmptySectionNote({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Text(
      message,
      style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: colors.onSurfaceVariant,
          ),
    );
  }
}

class _HeroStatCard extends StatelessWidget {
  const _HeroStatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.subtitle,
  });

  final IconData icon;
  final String label;
  final String value;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.primary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Icon(icon, color: colors.onPrimary, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: colors.onPrimary.withValues(alpha: 0.86),
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: colors.onPrimary,
                        fontWeight: FontWeight.w900,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colors.onPrimary.withValues(alpha: 0.82),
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

class _MetricRow extends StatelessWidget {
  const _MetricRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          Text(
            value,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w800,
                ),
          ),
        ],
      ),
    );
  }
}

class _NutritionSection extends StatelessWidget {
  const _NutritionSection({required this.controller});

  final ProfileDashboardController controller;

  @override
  Widget build(BuildContext context) {
    final byDay = controller.nutritionByDay;
    if (byDay.isEmpty) {
      return const _EmptySectionNote(message: 'No food logs yet this week.');
    }
    final entries = byDay.entries.toList();
    return Column(
      children: entries.asMap().entries.map((indexed) {
        final day = entries[indexed.key].key;
        final totals = entries[indexed.key].value;
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _NutritionDayCard(
            index: indexed.key + 1,
            date: day,
            totals: totals,
          ),
        );
      }).toList(),
    );
  }
}

class _NutritionDayCard extends StatelessWidget {
  const _NutritionDayCard({
    required this.index,
    required this.date,
    required this.totals,
  });

  final int index;
  final DateTime date;
  final NutritionTotalsModel totals;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: 0.86),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _RankBadge(rank: index, size: 26),
              const SizedBox(width: 10),
              Icon(Icons.calendar_today_outlined, color: colors.primary, size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  AppDateUtils.dayDateLabel(date),
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _MetricRow(label: 'Calories', value: '${totals.caloriesKcal} kcal'),
          _MetricRow(label: 'Protein', value: '${totals.proteinGrams} g'),
          _MetricRow(label: 'Carbs', value: '${totals.carbsGrams} g'),
          _MetricRow(label: 'Fat', value: '${totals.fatGrams} g'),
        ],
      ),
    );
  }
}

class _WaterSection extends StatelessWidget {
  const _WaterSection({required this.controller});

  final ProfileDashboardController controller;

  @override
  Widget build(BuildContext context) {
    final today = controller.waterMlToday;
    final week = controller.waterMlThisWeek;
    if (week == 0) {
      return const _EmptySectionNote(message: 'No water logged this week yet.');
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _HeroStatCard(
          icon: Icons.water_drop_rounded,
          label: 'This week',
          value: _amountLabel(week),
          subtitle: 'Today: ${_amountLabel(today)}',
        ),
      ],
    );
  }

  String _amountLabel(int amountMl) {
    if (amountMl >= 1000) {
      return '${(amountMl / 1000).toStringAsFixed(1)} L';
    }
    return '$amountMl ml';
  }
}

class _StepsSection extends StatelessWidget {
  const _StepsSection({required this.controller});

  final ProfileDashboardController controller;

  @override
  Widget build(BuildContext context) {
    final today = controller.stepsToday;
    final week = controller.stepsThisWeek;
    if (week == 0) {
      return const _EmptySectionNote(message: 'No steps logged this week yet.');
    }
    return _HeroStatCard(
      icon: Icons.directions_walk_rounded,
      label: 'This week',
      value: '$week steps',
      subtitle: 'Today: $today steps',
    );
  }
}

class _MedicinesSection extends StatelessWidget {
  const _MedicinesSection({required this.controller});

  final ProfileDashboardController controller;

  @override
  Widget build(BuildContext context) {
    final today = controller.todaysMedicines;
    final tomorrow = controller.tomorrowsMedicines;
    final adherence = controller.medicineAdherencePercent;

    if (controller.medicines.isEmpty) {
      return const _EmptySectionNote(message: 'No medicines added yet.');
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (adherence != null) ...[
          _HeroStatCard(
            icon: Icons.medication_rounded,
            label: 'Adherence (30 days)',
            value: '$adherence%',
            subtitle: '${controller.medicines.length} medicine(s) tracked',
          ),
          const SizedBox(height: 12),
        ],
        Text(
          'Today',
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 6),
        if (today.isEmpty)
          const _EmptySectionNote(message: 'Nothing scheduled today.')
        else
          ...today.map((medicine) => _MedicineDoseLine(medicine: medicine)),
        const SizedBox(height: 12),
        Text(
          'Tomorrow',
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 6),
        if (tomorrow.isEmpty)
          const _EmptySectionNote(message: 'Nothing scheduled tomorrow.')
        else
          ...tomorrow.map((medicine) => _MedicineDoseLine(medicine: medicine)),
      ],
    );
  }
}

class _MedicineDoseLine extends StatelessWidget {
  const _MedicineDoseLine({required this.medicine});

  final MedicineReminderModel medicine;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final doseLabels =
        medicine.doses.map((dose) => dose.time.format(context)).join(', ');
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.medication_outlined, size: 18, color: colors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${medicine.name} · $doseLabels',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}

class _MealPlanSection extends StatelessWidget {
  const _MealPlanSection({required this.controller});

  final ProfileDashboardController controller;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final plan = controller.activeMealPlan;
    if (plan == null) {
      return const _EmptySectionNote(message: 'No meal plan created yet.');
    }
    final adherence = controller.mealPlanAdherencePercent;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          plan.title,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 4),
        Text(
          'Purpose: ${plan.purpose}',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
        ),
        const SizedBox(height: 10),
        if (adherence == null)
          const _EmptySectionNote(
            message: 'Nothing scheduled from this plan this week.',
          )
        else
          _HeroStatCard(
            icon: Icons.restaurant_menu_rounded,
            label: 'Followed this week',
            value: '$adherence%',
            subtitle: plan.title,
          ),
      ],
    );
  }
}

class _RoutinePlanSection extends StatelessWidget {
  const _RoutinePlanSection({required this.controller});

  final ProfileDashboardController controller;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final plan = controller.activeRoutinePlan;
    if (plan == null) {
      return const _EmptySectionNote(message: 'No routine plan created yet.');
    }
    final adherence = controller.routineAdherencePercent;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          plan.title,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 4),
        Text(
          'Mode: ${plan.mode}',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
        ),
        const SizedBox(height: 10),
        if (adherence == null)
          const _EmptySectionNote(
            message: 'Nothing scheduled from this plan this week.',
          )
        else
          _HeroStatCard(
            icon: Icons.event_repeat_rounded,
            label: 'Done this week',
            value: '$adherence%',
            subtitle: plan.title,
          ),
      ],
    );
  }
}

class _FoodLogSection extends StatelessWidget {
  const _FoodLogSection({required this.controller});

  final ProfileDashboardController controller;

  @override
  Widget build(BuildContext context) {
    final entries = controller.foodEntries.take(15).toList();
    if (entries.isEmpty) {
      return const _EmptySectionNote(message: 'No food logs yet.');
    }
    return Column(
      children: entries
          .map(
            (entry) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _ProfileFoodLogTile(entry: entry),
            ),
          )
          .toList(),
    );
  }
}

class _ProfileFoodLogTile extends StatelessWidget {
  const _ProfileFoodLogTile({required this.entry});

  final FoodEntryModel entry;

  bool get _hasImage => entry.imageUrl != null && entry.imageUrl!.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final logText = entry.displayText;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: 0.74),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(14),
            ),
            clipBehavior: Clip.antiAlias,
            child: _hasImage
                ? Image.network(
                    entry.imageUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Icon(
                      Icons.restaurant_menu_rounded,
                      color: colors.primary,
                    ),
                  )
                : Icon(
                    entry.isDrink
                        ? Icons.local_drink_outlined
                        : Icons.restaurant_menu_rounded,
                    color: colors.primary,
                  ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        logText.isEmpty
                            ? (entry.isDrink ? 'Drink log' : 'Food log')
                            : logText,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                    Text(
                      AppDateUtils.shortTime(entry.createdAt),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  AppDateUtils.foodLogPeriodLabel(entry.createdAt),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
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

class _YourRankSection extends StatefulWidget {
  const _YourRankSection({super.key, required this.profile});

  final AccountProfileModel profile;

  @override
  State<_YourRankSection> createState() => _YourRankSectionState();
}

class _YourRankSectionState extends State<_YourRankSection> {
  final _social = Get.find<SocialController>();
  late Future<List<MapEntry<String, MapEntry<int, SocialRankItem>?>>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<MapEntry<String, MapEntry<int, SocialRankItem>?>>> _load() {
    return Future.wait(
      SocialController.rankMetrics.map((metric) async {
        final result = await _social.rankPositionForProfile(
          metric: metric,
          profileId: widget.profile.id,
        );
        return MapEntry(metric, result);
      }),
    );
  }

  IconData _iconFor(String metric) {
    switch (metric) {
      case 'water':
        return Icons.water_drop_outlined;
      case 'nutrition':
        return Icons.local_fire_department_outlined;
      case 'mealPlan':
        return Icons.restaurant_menu_rounded;
      case 'routine':
        return Icons.event_repeat_rounded;
      case 'steps':
      default:
        return Icons.directions_walk_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<MapEntry<String, MapEntry<int, SocialRankItem>?>>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.only(top: 4, bottom: 4),
            child: LinearProgressIndicator(minHeight: 2),
          );
        }
        final results = snapshot.data ?? const [];
        return Column(
          children: results.map((entry) {
            final rank = entry.value;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _RankMetricTile(
                icon: _iconFor(entry.key),
                label: _social.rankMetricLabel(entry.key),
                rank: rank,
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

class _RankMetricTile extends StatelessWidget {
  const _RankMetricTile({
    required this.icon,
    required this.label,
    required this.rank,
  });

  final IconData icon;
  final String label;
  final MapEntry<int, SocialRankItem>? rank;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: 0.74),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(icon, color: colors.primary, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  rank == null ? 'Not ranked yet' : rank!.value.scoreLabel,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                ),
              ],
            ),
          ),
          if (rank != null) ...[
            const SizedBox(width: 8),
            _RankBadge(rank: rank!.key, size: 36),
          ],
        ],
      ),
    );
  }
}
