import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/widgets/app_gradient_background.dart';
import '../../../core/widgets/app_loader.dart';
import '../../../core/widgets/hero_page_title.dart';
import '../../../data/models/routine_plan_model.dart';
import '../controllers/routine_plan_controller.dart';

class RoutinePlanView extends GetView<RoutinePlanController> {
  const RoutinePlanView({Key? key}) : super(key: key);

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
                  _CreateRoutineButton(controller: controller),
                ],
              ),
              const SizedBox(height: 18),
              const HeroPageTitle(
                lineOne: 'Shape your',
                lineTwoPrefix: 'daily',
                highlightWord: 'Routine',
              ),
              const SizedBox(height: 18),
              Obx(
                () => controller.isLoading.value
                    ? const AppLoader()
                    : controller.plans.isEmpty
                        ? const _EmptyRoutineCard()
                        : Column(
                            children: controller.plans
                                .map(
                                  (plan) => _SavedRoutineCard(
                                    plan: plan,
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

class _CreateRoutineButton extends StatelessWidget {
  const _CreateRoutineButton({required this.controller});

  final RoutinePlanController controller;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF3D5308),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () {
          controller.beginCreateFlow();
          _showCreateRoutineSheet(context, controller);
        },
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.add_rounded, color: Colors.white, size: 18),
              SizedBox(width: 6),
              Text(
                'Create',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyRoutineCard extends StatelessWidget {
  const _EmptyRoutineCard();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        children: [
          Icon(Icons.event_repeat_rounded, color: colors.primary, size: 38),
          const SizedBox(height: 10),
          Text(
            'No routine plans yet',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            'Create a normal, weekend, holiday, exam, or custom routine and track how well you follow it.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}

class _SavedRoutineCard extends StatelessWidget {
  const _SavedRoutineCard({
    required this.plan,
    required this.controller,
  });

  final RoutinePlanModel plan;
  final RoutinePlanController controller;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.event_repeat_rounded, color: colors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  plan.title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'Edit routine',
                onPressed: () {
                  controller.startEditingPlan(plan);
                  _showCreateRoutineSheet(context, controller);
                },
                icon: Icon(Icons.edit_outlined, color: colors.primary),
              ),
              Obx(() {
                final isDeleting = controller.deletingPlanId.value == plan.id;
                return IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Delete routine',
                  onPressed: isDeleting
                      ? null
                      : () => controller.confirmDeletePlan(plan),
                  icon: isDeleting
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: colors.error,
                          ),
                        )
                      : Icon(Icons.delete_outline_rounded, color: colors.error),
                );
              }),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            plan.mode,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w900,
                ),
          ),
          if (plan.context.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              plan.context,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
          const SizedBox(height: 10),
          ...plan.items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Obx(
                () {
                  final status = controller.statusForToday(
                    planId: plan.id,
                    itemId: item.id,
                  );
                  return _RoutineItemStatusTile(
                    item: item,
                    status: status,
                    onDone: () => controller.markItemStatus(
                      plan: plan,
                      item: item,
                      status: 'done',
                    ),
                    onDelayed: () => controller.markItemStatus(
                      plan: plan,
                      item: item,
                      status: 'delayed',
                    ),
                    onSkipped: () => controller.markItemStatus(
                      plan: plan,
                      item: item,
                      status: 'skipped',
                    ),
                  );
                },
              ),
            ),
          ),
          if (plan.aiSuggestion.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest.withValues(alpha: 0.84),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(plan.aiSuggestion),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () =>
                      _openRoutineReviewSheet(context, controller, plan),
                  icon: const Icon(Icons.auto_awesome_rounded),
                  label: const Text('Ask AI'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () =>
                      _openRoutineHistorySheet(context, controller, plan),
                  icon: const Icon(Icons.bar_chart_rounded),
                  label: const Text('Stats'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RoutineItemStatusTile extends StatelessWidget {
  const _RoutineItemStatusTile({
    required this.item,
    required this.status,
    required this.onDone,
    required this.onDelayed,
    required this.onSkipped,
  });

  final RoutinePlanItemModel item;
  final String status;
  final VoidCallback onDone;
  final VoidCallback onDelayed;
  final VoidCallback onSkipped;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: 0.74),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${item.time.format(context)} - ${item.endTime.format(context)} (est.) · ${item.title}',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                ),
              ),
              _RoutineStatusPill(status: status),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            [
              item.activityType,
              if (item.notes.isNotEmpty) item.notes,
              if (item.reminderEnabled) 'Reminder on',
            ].join(' · '),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: status == 'done' ? null : onDone,
                  child: const Text('Done'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: status == 'delayed' ? null : onDelayed,
                  child: const Text('Delayed'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: status == 'skipped' ? null : onSkipped,
                  child: const Text('Skipped'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RoutineStatusPill extends StatelessWidget {
  const _RoutineStatusPill({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final config = switch (status) {
      'done' => (
          label: 'Done',
          icon: Icons.check_circle_rounded,
          color: Colors.green,
        ),
      'delayed' => (
          label: 'Delayed',
          icon: Icons.timelapse_rounded,
          color: Colors.orange,
        ),
      'skipped' => (
          label: 'Skipped',
          icon: Icons.cancel_rounded,
          color: colors.error,
        ),
      _ => (
          label: 'Pending',
          icon: Icons.schedule_rounded,
          color: colors.primary,
        ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: config.color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(config.icon, size: 14, color: config.color),
          const SizedBox(width: 4),
          Text(
            config.label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: config.color,
                  fontWeight: FontWeight.w900,
                ),
          ),
        ],
      ),
    );
  }
}

Future<void> _openRoutineReviewSheet(
  BuildContext context,
  RoutinePlanController controller,
  RoutinePlanModel plan,
) {
  final colors = Theme.of(context).colorScheme;
  final future = controller.reviewSavedPlan(plan);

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
          heightFactor: 0.7,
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
              child: FutureBuilder<String>(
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
                      child: Text(
                        '$error',
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    );
                  } else {
                    body = SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: Text(
                        snapshot.data ?? '',
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              height: 1.45,
                            ),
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
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'AI review',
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

Future<void> _openRoutineHistorySheet(
  BuildContext context,
  RoutinePlanController controller,
  RoutinePlanModel plan,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _RoutineHistorySheet(controller: controller, plan: plan),
  );
}

enum _RoutineHistoryRangePreset { today, week, month, custom }

class _RoutineHistorySheet extends StatefulWidget {
  const _RoutineHistorySheet({required this.controller, required this.plan});

  final RoutinePlanController controller;
  final RoutinePlanModel plan;

  @override
  State<_RoutineHistorySheet> createState() => _RoutineHistorySheetState();
}

class _RoutineHistorySheetState extends State<_RoutineHistorySheet> {
  _RoutineHistoryRangePreset _preset = _RoutineHistoryRangePreset.week;
  DateTimeRange? _customRange;
  late Future<void> _loadFuture;

  @override
  void initState() {
    super.initState();
    _loadFuture = _load();
  }

  Future<void> _load() {
    final range = _activeRange();
    return widget.controller.loadItemLogs(
      start: range.start,
      end: range.end,
      showMessage: false,
    );
  }

  _DateRange _activeRange() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    switch (_preset) {
      case _RoutineHistoryRangePreset.week:
        return _DateRange(today.subtract(const Duration(days: 6)), today);
      case _RoutineHistoryRangePreset.month:
        return _DateRange(today.subtract(const Duration(days: 29)), today);
      case _RoutineHistoryRangePreset.custom:
        final custom = _customRange;
        if (custom == null) {
          return _DateRange(today, today);
        }
        return _DateRange(
          DateTime(custom.start.year, custom.start.month, custom.start.day),
          DateTime(custom.end.year, custom.end.month, custom.end.day),
        );
      case _RoutineHistoryRangePreset.today:
        return _DateRange(today, today);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final range = _activeRange();
    return SafeArea(
      top: false,
      child: FractionallySizedBox(
        heightFactor: 0.85,
        child: Container(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            border: Border.all(color: colors.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
            child: Column(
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
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${widget.plan.title} · Stats',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Get.back<void>(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _RoutineSelectableChip(
                        label: 'Today',
                        selected:
                            _preset == _RoutineHistoryRangePreset.today,
                        onTap: () => setState(
                          () => _preset = _RoutineHistoryRangePreset.today,
                        ),
                      ),
                      const SizedBox(width: 8),
                      _RoutineSelectableChip(
                        label: '7 days',
                        selected: _preset == _RoutineHistoryRangePreset.week,
                        onTap: () => setState(
                          () => _preset = _RoutineHistoryRangePreset.week,
                        ),
                      ),
                      const SizedBox(width: 8),
                      _RoutineSelectableChip(
                        label: '30 days',
                        selected: _preset == _RoutineHistoryRangePreset.month,
                        onTap: () => setState(
                          () => _preset = _RoutineHistoryRangePreset.month,
                        ),
                      ),
                      const SizedBox(width: 8),
                      _RoutineSelectableChip(
                        label: 'Custom',
                        selected:
                            _preset == _RoutineHistoryRangePreset.custom,
                        onTap: () async {
                          final picked = await showDateRangePicker(
                            context: context,
                            firstDate: DateTime(2020),
                            lastDate: DateTime.now(),
                            initialDateRange: _customRange,
                          );
                          if (picked == null) return;
                          setState(() {
                            _customRange = picked;
                            _preset = _RoutineHistoryRangePreset.custom;
                          });
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: FutureBuilder<void>(
                    future: _loadFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState ==
                          ConnectionState.waiting) {
                        return const Center(child: AppLoader());
                      }
                      return Obx(() {
                        final stats = _RoutinePlanRangeStats.from(
                          plan: widget.plan,
                          logs: widget.controller.itemLogs,
                          range: range,
                        );
                        return SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (stats.totalScheduled == 0)
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: colors.surfaceContainerHighest
                                        .withValues(alpha: 0.86),
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                  child: const Text(
                                    'No scheduled activities in this date range.',
                                  ),
                                )
                              else ...[
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: colors.primary,
                                    borderRadius: BorderRadius.circular(24),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.insights_rounded,
                                        color: colors.onPrimary,
                                        size: 30,
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Adherence',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .labelLarge
                                                  ?.copyWith(
                                                    color: colors.onPrimary
                                                        .withValues(
                                                          alpha: 0.86,
                                                        ),
                                                    fontWeight:
                                                        FontWeight.w700,
                                                  ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              '${stats.adherencePercent}%',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .headlineSmall
                                                  ?.copyWith(
                                                    color: colors.onPrimary,
                                                    fontWeight:
                                                        FontWeight.w900,
                                                  ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              '${stats.done} done · ${stats.delayed} delayed · ${stats.skipped} skipped · ${stats.missed} missed',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodySmall
                                                  ?.copyWith(
                                                    color: colors.onPrimary
                                                        .withValues(
                                                          alpha: 0.82,
                                                        ),
                                                  ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 16),
                                ...stats.details.map(
                                  (detail) =>
                                      _RoutineHistoryDetailTile(detail: detail),
                                ),
                              ],
                            ],
                          ),
                        );
                      });
                    },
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

class _RoutineHistoryDetailTile extends StatelessWidget {
  const _RoutineHistoryDetailTile({required this.detail});

  final _RoutineHistoryDetail detail;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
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
              Icon(Icons.event_available_outlined, color: colors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '${detail.timeLabel} · ${detail.title}',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                ),
              ),
              Text(
                '${detail.done}/${detail.total} done',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w900,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${detail.activityType} · ${detail.done} done · ${detail.delayed} delayed · ${detail.skipped} skipped · ${detail.missed} missed · ${detail.pending} pending',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}

class _RoutinePlanRangeStats {
  const _RoutinePlanRangeStats({
    required this.totalScheduled,
    required this.done,
    required this.delayed,
    required this.skipped,
    required this.missed,
    required this.pending,
    required this.details,
  });

  final int totalScheduled;
  final int done;
  final int delayed;
  final int skipped;
  final int missed;
  final int pending;
  final List<_RoutineHistoryDetail> details;

  int get adherencePercent =>
      totalScheduled == 0 ? 0 : ((done / totalScheduled) * 100).round();

  factory _RoutinePlanRangeStats.from({
    required RoutinePlanModel plan,
    required List<RoutineItemLogModel> logs,
    required _DateRange range,
  }) {
    final logsByKey = {
      for (final log in logs.where((log) => log.planId == plan.id))
        _routineLogKey(log.itemId, log.logDate): log,
    };
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final planStart = DateTime(
      plan.createdAt.year,
      plan.createdAt.month,
      plan.createdAt.day,
    );
    final start = planStart.isAfter(range.start) ? planStart : range.start;
    final end = range.end;

    var totalScheduled = 0;
    var done = 0;
    var delayed = 0;
    var skipped = 0;
    var missed = 0;
    var pending = 0;
    final details = <_RoutineHistoryDetail>[];

    if (!start.isAfter(end)) {
      for (final item in plan.items) {
        var itemDone = 0;
        var itemDelayed = 0;
        var itemSkipped = 0;
        var itemMissed = 0;
        var itemPending = 0;
        var itemTotal = 0;
        var cursor = start;
        while (!cursor.isAfter(end)) {
          itemTotal++;
          totalScheduled++;
          final status =
              logsByKey[_routineLogKey(item.id, cursor)]?.status ?? 'pending';
          if (status == 'done') {
            done++;
            itemDone++;
          } else if (status == 'delayed') {
            delayed++;
            itemDelayed++;
          } else if (status == 'skipped') {
            skipped++;
            itemSkipped++;
          } else if (cursor.isBefore(today)) {
            missed++;
            itemMissed++;
          } else {
            pending++;
            itemPending++;
          }
          cursor = cursor.add(const Duration(days: 1));
        }
        details.add(
          _RoutineHistoryDetail(
            title: item.title,
            activityType: item.activityType,
            timeLabel:
                '${item.hour.toString().padLeft(2, '0')}:${item.minute.toString().padLeft(2, '0')}',
            total: itemTotal,
            done: itemDone,
            delayed: itemDelayed,
            skipped: itemSkipped,
            missed: itemMissed,
            pending: itemPending,
          ),
        );
      }
    }

    details.sort((a, b) => b.done.compareTo(a.done));
    return _RoutinePlanRangeStats(
      totalScheduled: totalScheduled,
      done: done,
      delayed: delayed,
      skipped: skipped,
      missed: missed,
      pending: pending,
      details: details,
    );
  }
}

class _RoutineHistoryDetail {
  const _RoutineHistoryDetail({
    required this.title,
    required this.activityType,
    required this.timeLabel,
    required this.total,
    required this.done,
    required this.delayed,
    required this.skipped,
    required this.missed,
    required this.pending,
  });

  final String title;
  final String activityType;
  final String timeLabel;
  final int total;
  final int done;
  final int delayed;
  final int skipped;
  final int missed;
  final int pending;
}

String _routineLogKey(String itemId, DateTime date) {
  final day = DateTime(date.year, date.month, date.day);
  return '$itemId|${day.toIso8601String()}';
}

class _DateRange {
  const _DateRange(this.start, this.end);

  final DateTime start;
  final DateTime end;
}

void _showCreateRoutineSheet(
  BuildContext context,
  RoutinePlanController controller,
) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _CreateRoutineSheet(controller: controller),
  );
}

class _CreateRoutineSheet extends StatelessWidget {
  const _CreateRoutineSheet({required this.controller});

  final RoutinePlanController controller;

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
            child: Column(
              children: [
                const SizedBox(height: 14),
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
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
                  child: Obx(
                    () => Text(
                      controller.editingPlanId.value != null
                          ? 'Edit routine plan'
                          : 'Create routine plan',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
                  child: _StepProgressHeader(controller: controller),
                ),
                Expanded(
                  child: Obx(
                    () => ListView(
                      padding: const EdgeInsets.fromLTRB(18, 18, 18, 22),
                      children: _stepChildren(context, controller.currentStep.value),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
                  child: _StepNavRow(controller: controller),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _stepChildren(BuildContext context, int step) {
    switch (step) {
      case 0:
        return _basicsStep(context);
      default:
        return _wantStep();
    }
  }

  List<Widget> _basicsStep(BuildContext context) {
    return [
      const _StepDescription(
        text: 'Name this routine and describe your current day — job '
            'timing, working days, sleep/wake time, and habits you already '
            "do. None of this is added to your schedule directly — it's "
            'just context, and some of it is used if you ask AI to '
            'review your routine.',
      ),
      const SizedBox(height: 14),
      TextField(
        controller: controller.titleController,
        decoration: const InputDecoration(
          labelText: 'Routine title',
          hintText: 'My normal workday routine',
        ),
      ),
      const SizedBox(height: 12),
      Obx(
        () => DropdownButtonFormField<String>(
          initialValue: controller.selectedMode.value,
          decoration: const InputDecoration(labelText: 'Routine mode'),
          items: controller.modes
              .map(
                (item) => DropdownMenuItem(value: item, child: Text(item)),
              )
              .toList(),
          onChanged: (value) {
            if (value != null) {
              controller.selectedMode.value = value;
            }
          },
        ),
      ),
      const SizedBox(height: 12),
      Obx(
        () => DropdownButtonFormField<String>(
          initialValue: controller.selectedLifeType.value,
          decoration: const InputDecoration(labelText: 'Life type'),
          items: controller.lifeTypes
              .map(
                (item) => DropdownMenuItem(value: item, child: Text(item)),
              )
              .toList(),
          onChanged: (value) {
            if (value != null) {
              controller.selectedLifeType.value = value;
            }
          },
        ),
      ),
      const SizedBox(height: 16),
      Text(
        'Job/work timing',
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w800,
            ),
      ),
      const SizedBox(height: 8),
      Obx(
        () => Row(
          children: [
            Expanded(
              child: _TimePickerField(
                label: 'Start',
                time: controller.jobStartTime.value,
                onTap: () => controller.pickJobStartTime(context),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _TimePickerField(
                label: 'End',
                time: controller.jobEndTime.value,
                onTap: () => controller.pickJobEndTime(context),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      Text(
        'Working days',
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w800,
            ),
      ),
      const SizedBox(height: 8),
      Obx(
        () => Wrap(
          spacing: 8,
          runSpacing: 8,
          children: List.generate(7, (index) {
            final weekday = index + 1;
            final selected = controller.workingDays.contains(weekday);
            return _RoutineSelectableChip(
              label: controller.weekdayLabel(weekday),
              selected: selected,
              onTap: () => controller.toggleWorkingDay(weekday),
            );
          }),
        ),
      ),
      const SizedBox(height: 6),
      Obx(() {
        final off = controller.offDays;
        final label = controller.workingDays.isEmpty
            ? 'Every day'
            : off.isEmpty
                ? 'None'
                : off.map(controller.weekdayLabel).join(', ');
        return Text(
          'Off days: $label',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        );
      }),
      const SizedBox(height: 16),
      Text(
        'Sleep / wake time',
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w800,
            ),
      ),
      const SizedBox(height: 8),
      Obx(
        () => Row(
          children: [
            Expanded(
              child: _TimePickerField(
                label: 'Wake',
                time: controller.wakeTime.value,
                onTap: () => controller.pickWakeTime(context),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _TimePickerField(
                label: 'Nap',
                time: controller.napTime.value,
                onTap: () => controller.pickNapTime(context),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _TimePickerField(
                label: 'Sleep',
                time: controller.sleepTime.value,
                onTap: () => controller.pickSleepTime(context),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      TextField(
        controller: controller.goalController,
        decoration: const InputDecoration(
          labelText: 'Routine goal',
          hintText: 'Better sleep, productivity, exam prep, calm days',
        ),
      ),
      const SizedBox(height: 12),
      TextField(
        controller: controller.constraintsController,
        maxLines: 2,
        decoration: const InputDecoration(
          labelText: 'Constraints',
          hintText: 'Commute, children, health limits, night shift',
        ),
      ),
      const SizedBox(height: 12),
      _PersonalPreferences(controller: controller),
    ];
  }

  List<Widget> _wantStep() {
    return [
      const _StepDescription(
        text: 'The routine you want — add each activity you want to build '
            'into your day, with an estimated time. These become your '
            'daily checklist to mark Done, Delayed, or Skipped.',
      ),
      const SizedBox(height: 14),
      _AddRoutineActivityBlock(controller: controller),
      const SizedBox(height: 12),
      Obx(
        () => Column(
          children: controller.draftItems
              .map(
                (item) => _DraftRoutineTile(
                  item: item,
                  onRemove: () => controller.removeDraftActivity(item),
                ),
              )
              .toList(),
        ),
      ),
    ];
  }
}

class _StepDescription extends StatelessWidget {
  const _StepDescription({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, size: 18, color: colors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colors.onSurface,
                    height: 1.35,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepProgressHeader extends StatelessWidget {
  const _StepProgressHeader({required this.controller});

  final RoutinePlanController controller;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    const labels = RoutinePlanController.createStepLabels;
    return Obx(() {
      final current = controller.currentStep.value;
      return Row(
        children: List.generate(labels.length * 2 - 1, (index) {
          if (index.isOdd) {
            final leftStep = index ~/ 2;
            final connectorActive = current > leftStep;
            return Expanded(
              child: Container(
                height: 2,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                color: connectorActive ? colors.primary : colors.outlineVariant,
              ),
            );
          }
          final step = index ~/ 2;
          final isDone = step < current;
          final isActive = step == current;
          return GestureDetector(
            onTap: () => controller.goToStep(step),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isDone || isActive
                        ? colors.primary
                        : colors.surfaceContainerHighest,
                    border: Border.all(
                      color: isActive || isDone
                          ? colors.primary
                          : colors.outlineVariant,
                      width: isActive ? 2 : 1,
                    ),
                  ),
                  child: isDone
                      ? Icon(Icons.check_rounded, size: 15, color: colors.onPrimary)
                      : Text(
                          '${step + 1}',
                          style: TextStyle(
                            color: isActive
                                ? colors.onPrimary
                                : colors.onSurfaceVariant,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                ),
                const SizedBox(height: 4),
                Text(
                  labels[step],
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: isActive
                            ? colors.primary
                            : colors.onSurfaceVariant,
                        fontWeight: isActive ? FontWeight.w900 : FontWeight.w600,
                      ),
                ),
              ],
            ),
          );
        }),
      );
    });
  }
}

class _StepNavRow extends StatelessWidget {
  const _StepNavRow({required this.controller});

  final RoutinePlanController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final isFirst = controller.isFirstCreateStep;
      final isLast = controller.isLastCreateStep;
      final isSaving = controller.isSaving.value;
      final isEditing = controller.editingPlanId.value != null;
      return Row(
        children: [
          if (!isFirst) ...[
            Expanded(
              child: OutlinedButton(
                onPressed: isSaving ? null : controller.previousStep,
                child: const Text('Back'),
              ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: FilledButton(
              onPressed: isLast
                  ? (isSaving ? null : controller.saveRoutinePlan)
                  : controller.nextStep,
              child: Text(
                isLast
                    ? (isSaving
                        ? 'Saving...'
                        : (isEditing ? 'Update' : 'Save'))
                    : 'Next',
              ),
            ),
          ),
        ],
      );
    });
  }
}

class _TimePickerField extends StatelessWidget {
  const _TimePickerField({
    required this.label,
    required this.time,
    required this.onTap,
  });

  final String label;
  final TimeOfDay? time;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: const Icon(Icons.schedule_outlined),
        ),
        child: Text(time != null ? time!.format(context) : 'Not set'),
      ),
    );
  }
}

class _RoutineSelectableChip extends StatelessWidget {
  const _RoutineSelectableChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: colors.primary,
      labelStyle: TextStyle(
        color: selected ? colors.onPrimary : colors.onSurface,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}

class _PersonalPreferences extends StatelessWidget {
  const _PersonalPreferences({required this.controller});

  final RoutinePlanController controller;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: 0.74),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Current habits',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
          ),
          const SizedBox(height: 2),
          Text(
            'What do you already do for yourself — habits, hobbies, '
            'self-care, whatever is already part of your day. AI uses '
            'this as context when reviewing your routine.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 10),
          Obx(
            () => Wrap(
              spacing: 8,
              runSpacing: 8,
              children: controller.personalPreferenceOptions.map((option) {
                final selected = controller.personalPreferences.contains(option);
                return _RoutineSelectableChip(
                  label: option,
                  selected: selected,
                  onTap: () => controller.togglePreferenceOption(option),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: TextField(
                  controller: controller.customPreferenceController,
                  decoration: const InputDecoration(
                    labelText: 'Add anything else',
                    hintText: 'e.g. Gym, Reading, Cooking',
                  ),
                  onSubmitted: (_) => controller.addCustomPreference(),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                onPressed: controller.addCustomPreference,
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
          Obx(() {
            if (controller.personalPreferences.isEmpty) {
              return const SizedBox.shrink();
            }
            return Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: controller.personalPreferences.map((preference) {
                  return Chip(
                    label: Text(preference),
                    onDeleted: () => controller.removePreference(preference),
                    backgroundColor: colors.primary.withValues(alpha: 0.12),
                    labelStyle: TextStyle(
                      color: colors.primary,
                      fontWeight: FontWeight.w800,
                    ),
                    deleteIconColor: colors.primary,
                    side: BorderSide.none,
                  );
                }).toList(),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _AddRoutineActivityBlock extends StatelessWidget {
  const _AddRoutineActivityBlock({required this.controller});

  final RoutinePlanController controller;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Obx(
            () => DropdownButtonFormField<String>(
              initialValue: controller.selectedActivityType.value,
              decoration: const InputDecoration(labelText: 'Activity type'),
              items: controller.activityTypes
                  .map(
                    (item) =>
                        DropdownMenuItem(value: item, child: Text(item)),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  controller.selectedActivityType.value = value;
                }
              },
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Obx(
                  () => _TimePickerField(
                    label: 'Start',
                    time: controller.selectedActivityTime.value,
                    onTap: () => controller.pickActivityTime(context),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Obx(
                  () => _TimePickerField(
                    label: 'End',
                    time: controller.selectedActivityEndTime.value,
                    onTap: () => controller.pickActivityEndTime(context),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Times are estimated — routines are flexible.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: controller.activityTitleController,
            decoration: const InputDecoration(
              labelText: 'Activity title',
              hintText: 'Wake up, office work, read book, study block',
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: controller.activityNotesController,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Notes',
              hintText: 'What should happen during this routine block',
            ),
          ),
          const SizedBox(height: 8),
          Obx(
            () => SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Reminder'),
              value: controller.reminderEnabled.value,
              onChanged: (value) => controller.reminderEnabled.value = value,
            ),
          ),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: controller.addDraftActivity,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add activity'),
            ),
          ),
        ],
      ),
    );
  }
}

class _DraftRoutineTile extends StatelessWidget {
  const _DraftRoutineTile({
    required this.item,
    required this.onRemove,
  });

  final RoutinePlanItemModel item;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.event_available_outlined),
      title: Text(
        '${item.time.format(context)} - ${item.endTime.format(context)} (est.) · ${item.title}',
      ),
      subtitle: Text(item.activityType),
      trailing: IconButton(
        onPressed: onRemove,
        icon: const Icon(Icons.close_rounded),
      ),
    );
  }
}

