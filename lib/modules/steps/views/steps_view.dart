import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:imhealthee/modules/steps/controllers/steps_controller.dart';

import '../../../core/widgets/hero_page_title.dart';
import '../utils/steps_analytics.dart';

class StepsView extends GetView<StepsController> {
  const StepsView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Obx(
          () => RefreshIndicator(
            onRefresh: controller.loadSteps,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Padding(
                  padding: EdgeInsets.only(bottom: 24, top: 4),
                  child: HeroPageTitle(
                    lineOne: "Let's Make you",
                    lineTwoPrefix: 'More',
                    highlightWord: 'active',
                  ),
                ),
                if (controller.isLoading.value)
                  const Padding(
                    padding: EdgeInsets.only(top: 48),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (!controller.hasHealthAccess.value)
                  _ConnectHealthCard(controller: controller)
                else ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Today',
                                  style:
                                      Theme.of(context).textTheme.titleMedium,
                                ),
                              ),
                              TextButton.icon(
                                onPressed: controller.isSyncing.value
                                    ? null
                                    : controller.syncFromDevice,
                                icon: controller.isSyncing.value
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(Icons.sync_rounded),
                                label: Text(
                                  controller.isSyncing.value
                                      ? 'Syncing...'
                                      : 'Sync steps',
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            '${controller.todaySteps.value}',
                            style: Theme.of(context)
                                .textTheme
                                .headlineMedium
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 4),
                          Text('Goal ${controller.stepGoal.value} steps'),
                          const SizedBox(height: 16),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              minHeight: 10,
                              value: controller.progress,
                              backgroundColor: colors.outlineVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _MetricCard(
                          title: 'Distance',
                          value:
                              '${controller.distanceKm.value.toStringAsFixed(1)} km',
                          icon: Icons.route_outlined,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _MetricCard(
                          title: 'Active',
                          value: '${controller.activeMinutes.value} min',
                          icon: Icons.timer_outlined,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _MetricCard(
                    title: 'Calories burned',
                    value: '${controller.caloriesBurned.value} kcal',
                    icon: Icons.local_fire_department_outlined,
                  ),
                  const SizedBox(height: 20),
                  _StepsRangeTabs(controller: controller),
                  const SizedBox(height: 14),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            controller.chartTitle,
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            controller.periodSummaryLabel,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 18),
                          _StepsBarChart(
                            points: controller.chartPoints,
                            color: colors.primary,
                          ),
                          const SizedBox(height: 18),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: colors.surfaceContainerHighest.withValues(
                                alpha: 0.75,
                              ),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Current ${_rangeTitle(controller.selectedRange.value)}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelLarge
                                      ?.copyWith(
                                        color: colors.primary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${controller.currentPeriodSteps} steps',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w800),
                                ),
                                if (controller.currentPeriodLabel.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    controller.currentPeriodLabel,
                                    style: Theme.of(context).textTheme.bodyMedium,
                                  ),
                                ],
                                const SizedBox(height: 10),
                                Text(
                                  controller.comparisonText,
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _rangeTitle(StepsRange range) {
    switch (range) {
      case StepsRange.daily:
        return 'day';
      case StepsRange.weekly:
        return 'week';
      case StepsRange.monthly:
        return 'month';
      case StepsRange.yearly:
        return 'year';
    }
  }
}

class _StepsRangeTabs extends StatelessWidget {
  const _StepsRangeTabs({required this.controller});

  final StepsController controller;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: StepsRange.values
            .map(
              (range) => Padding(
                padding: const EdgeInsets.only(right: 10),
                child: _RangePill(
                  label: _labelFor(range),
                  isActive: controller.selectedRange.value == range,
                  onTap: () => controller.selectedRange.value = range,
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  String _labelFor(StepsRange range) {
    switch (range) {
      case StepsRange.daily:
        return 'Daily';
      case StepsRange.weekly:
        return 'Weekly';
      case StepsRange.monthly:
        return 'Monthly';
      case StepsRange.yearly:
        return 'Yearly';
    }
  }
}

class _RangePill extends StatelessWidget {
  const _RangePill({
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  final String label;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const activeColor = Color(0xFF3D5308);
    return Material(
      color: isActive ? activeColor : Colors.white,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: activeColor.withValues(alpha: 0.7)),
          ),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: isActive ? Colors.white : activeColor,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ),
      ),
    );
  }
}

class _StepsBarChart extends StatelessWidget {
  const _StepsBarChart({
    required this.points,
    required this.color,
  });

  final List<StepChartPoint> points;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return const SizedBox.shrink();
    }

    final values = points.map((point) => point.value).toList();
    final maxValue = values.reduce((a, b) => a > b ? a : b);
    final safeMax = maxValue == 0 ? 1 : maxValue;

    return SizedBox(
      height: 220,
      // Bars used to be pure Expanded, so they always split the full width
      // between them. On the yearly view that means two points each taking
      // half the screen — and with a 999 corner radius a bar that wide stops
      // looking like a bar at all and renders as one huge blob. Capping the
      // width and deriving the radius from it keeps a bar looking like a bar
      // whether there are 2 points or 30.
      child: LayoutBuilder(
        builder: (context, constraints) {
          final slotWidth = constraints.maxWidth / points.length;
          final barWidth = math.min(
            _maxBarWidth,
            math.max(_minBarWidth, slotWidth - 12),
          );
          // Half the width gives the intended pill shape at any size, and can
          // never round more than the bar actually is.
          final radius = barWidth / 2;

          return Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: points
            .map(
              (point) => Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        _shortValue(point.value),
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: FractionallySizedBox(
                            heightFactor:
                                (point.value / safeMax).clamp(0.0, 1.0),
                            child: Center(
                              child: SizedBox(
                                width: barWidth,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: color,
                                    borderRadius:
                                        BorderRadius.circular(radius),
                                    boxShadow: [
                                      BoxShadow(
                                        color: color.withValues(alpha: 0.25),
                                        blurRadius: 16,
                                        offset: const Offset(0, 8),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        point.label,
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ],
                  ),
                ),
              ),
            )
            .toList(),
          );
        },
      ),
    );
  }

  /// Wide enough to read, narrow enough that two yearly points still look like
  /// bars rather than filling half the screen each.
  static const double _maxBarWidth = 34;
  static const double _minBarWidth = 6;

  String _shortValue(int value) {
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(1)}M';
    }
    if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(1)}k';
    }
    return '$value';
  }
}

class _ConnectHealthCard extends StatelessWidget {
  const _ConnectHealthCard({required this.controller});

  final StepsController controller;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Connect step data',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 10),
            Text(
              controller.errorMessage.value ??
                  'Allow Apple Health or Health Connect, then sync to log '
                      "this profile's steps.",
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed:
                  controller.isSyncing.value ? null : controller.syncFromDevice,
              child: Text(
                controller.isSyncing.value ? 'Syncing...' : 'Sync steps',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.title,
    required this.value,
    required this.icon,
  });

  final String title;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon),
            const SizedBox(height: 12),
            Text(title, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 4),
            Text(
              value,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
