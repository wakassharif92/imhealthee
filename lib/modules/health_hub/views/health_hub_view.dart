import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/app_gradient_background.dart';
import '../../../core/widgets/app_loader.dart';
import '../../../core/widgets/hero_page_title.dart';
import '../../../data/models/health_hub_models.dart';
import '../controllers/health_hub_controller.dart';

class HealthHubView extends GetView<HealthHubController> {
  const HealthHubView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    // NestedScrollView rather than a ListView containing a fixed-height
    // TabBarView: with two stacked scrollables the page and the tab list
    // fought over every drag, so whichever one the finger landed on moved
    // and the other stayed put. Here the header scrolls away, the tab chips
    // pin, and the tab's own list carries on in the same motion.
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: AppGradientBackground(
          child: SafeArea(
            bottom: false,
            child: NestedScrollView(
              headerSliverBuilder: (context, innerBoxIsScrolled) => [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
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
                            _AddHealthButton(controller: controller),
                          ],
                        ),
                        const SizedBox(height: 18),
                        const HeroPageTitle(
                          lineOne: 'Your personal',
                          lineTwoPrefix: 'Health',
                          highlightWord: 'Hub',
                        ),
                        const SizedBox(height: 18),
                        _OverviewCards(controller: controller),
                        const SizedBox(height: 18),
                      ],
                    ),
                  ),
                ),
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _TabChipsHeaderDelegate(
                    background: colors.surface.withValues(alpha: 0.96),
                    borderColor: colors.outlineVariant,
                  ),
                ),
              ],
              body: Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: colors.surface.withValues(alpha: 0.9),
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(26),
                  ),
                  border: Border(
                    left: BorderSide(color: colors.outlineVariant),
                    right: BorderSide(color: colors.outlineVariant),
                    bottom: BorderSide(color: colors.outlineVariant),
                  ),
                ),
                child: TabBarView(
                  children: [
                    Obx(
                      () => controller.isLoading.value
                          ? const AppLoader()
                          : _MedicinesTab(controller: controller),
                    ),
                    Obx(
                      () => controller.isLoading.value
                          ? const AppLoader()
                          : _VitalsTab(controller: controller),
                    ),
                    Obx(
                      () => controller.isLoading.value
                          ? const AppLoader()
                          : _AppointmentsTab(controller: controller),
                    ),
                    Obx(
                      () => controller.isLoading.value
                          ? const AppLoader()
                          : _RecordsTab(controller: controller),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Keeps the Medicines/Vitals/Visits/Records chips visible while the tab's
/// own list scrolls underneath them.
class _TabChipsHeaderDelegate extends SliverPersistentHeaderDelegate {
  const _TabChipsHeaderDelegate({
    required this.background,
    required this.borderColor,
  });

  final Color background;
  final Color borderColor;

  static const _height = 74.0;

  @override
  double get minExtent => _height;

  @override
  double get maxExtent => _height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        height: _height,
        decoration: BoxDecoration(
          color: background,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          border: Border(
            top: BorderSide(color: borderColor),
            left: BorderSide(color: borderColor),
            right: BorderSide(color: borderColor),
          ),
        ),
        child: const _HealthHubTabChips(),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _TabChipsHeaderDelegate oldDelegate) {
    return oldDelegate.background != background ||
        oldDelegate.borderColor != borderColor;
  }
}

class _HealthHubTabChips extends StatefulWidget {
  const _HealthHubTabChips();

  @override
  State<_HealthHubTabChips> createState() => _HealthHubTabChipsState();
}

class _HealthHubTabChipsState extends State<_HealthHubTabChips> {
  static const _labels = ['Medicines', 'Vitals', 'Visits', 'Records'];

  TabController? _tabController;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = DefaultTabController.of(context);
    if (controller != _tabController) {
      _tabController?.removeListener(_onTabChanged);
      _tabController = controller;
      _tabController?.addListener(_onTabChanged);
    }
  }

  void _onTabChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _tabController?.removeListener(_onTabChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selectedIndex = _tabController?.index ?? 0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 4),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: List.generate(
            _labels.length,
            (index) => _HistoryFilterChip(
              label: _labels[index],
              selected: selectedIndex == index,
              onTap: () => _tabController?.animateTo(index),
            ),
          ),
        ),
      ),
    );
  }
}

class _OverviewCards extends StatelessWidget {
  const _OverviewCards({required this.controller});

  final HealthHubController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          _HubMetricCard(
            icon: Icons.medication_outlined,
            label: 'Medicines',
            value: '${controller.medicines.length}',
            onTap: () => DefaultTabController.of(context).animateTo(0),
            onAddTap: () => _openSheet(context, 'medicine', controller),
          ),
          _HubMetricCard(
            icon: Icons.monitor_heart_outlined,
            label: 'Vitals',
            value: '${controller.vitals.length}',
            onTap: () => DefaultTabController.of(context).animateTo(1),
            onAddTap: () => _openSheet(context, 'vital', controller),
          ),
          _HubMetricCard(
            icon: Icons.event_available_outlined,
            label: 'Visits',
            value: '${controller.appointments.length}',
            onTap: () => DefaultTabController.of(context).animateTo(2),
            onAddTap: () => _openSheet(context, 'appointment', controller),
          ),
          _HubMetricCard(
            icon: Icons.folder_copy_outlined,
            label: 'Records',
            value: '${controller.notes.length}',
            onTap: () => DefaultTabController.of(context).animateTo(3),
            onAddTap: () => _openSheet(context, 'note', controller),
          ),
        ],
      ),
    );
  }
}

class _HubMetricCard extends StatelessWidget {
  const _HubMetricCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
    required this.onAddTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;
  final VoidCallback onAddTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      width: 156,
      child: Material(
        color: colors.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: colors.primary.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: colors.primary, size: 18),
                ),
                const SizedBox(height: 10),
                Text(
                  value,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                ),
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 10),
                Material(
                  color: const Color(0xFF3D5308),
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: onAddTap,
                    child: const Padding(
                      padding: EdgeInsets.all(6),
                      child: Icon(
                        Icons.add_rounded,
                        color: Colors.white,
                        size: 16,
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

class _AddHealthButton extends StatelessWidget {
  const _AddHealthButton({required this.controller});

  final HealthHubController controller;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      onSelected: (value) => _openSheet(context, value, controller),
      itemBuilder: (_) => const [
        PopupMenuItem(value: 'medicine', child: Text('Add medicine')),
        PopupMenuItem(value: 'vital', child: Text('Add vital')),
        PopupMenuItem(
          value: 'vital_reminder',
          child: Text('Set vital reminder'),
        ),
        PopupMenuItem(value: 'appointment', child: Text('Add appointment')),
        PopupMenuItem(
          value: 'health_reminder',
          child: Text('Set health reminder'),
        ),
        PopupMenuItem(value: 'note', child: Text('Add note/report')),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFF3D5308),
          borderRadius: BorderRadius.circular(999),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.add_rounded, color: Colors.white, size: 18),
            SizedBox(width: 6),
            Text(
              'Add',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MedicinesTab extends StatelessWidget {
  const _MedicinesTab({required this.controller});

  final HealthHubController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.medicines.isEmpty) {
        return ListView(
          key: const PageStorageKey('health-hub-medicines'),
          padding: const EdgeInsets.fromLTRB(14, 40, 14, 56),
          children: [
            Text(
              'No medicines yet.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 6),
            Text(
              'Add a scheduled medicine, or log one you have just taken.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: () => _openSheet(context, 'medicine', controller),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add medicine'),
            ),
          ],
        );
      }
      // Only scheduled medicines drive the daily checklist — an as-needed
      // medicine has no dose times, so it would render a row that can never
      // be ticked.
      final daySections =
          _buildMedicineDaySections(controller.scheduledMedicines);
      final asNeeded = controller.asNeededMedicines;
      return ListView(
        key: const PageStorageKey('health-hub-medicines'),
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 56),
        children: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () =>
                      _openMedicineHistorySheet(context, controller),
                  icon: const Icon(Icons.query_stats_rounded),
                  label: const Text('History'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () =>
                      _openManageMedicinesSheet(context, controller),
                  icon: const Icon(Icons.medication_outlined),
                  label: const Text('Manage'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (asNeeded.isNotEmpty) ...[
            Text(
              'Taken as needed',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              'Doses logged outside a schedule. No reminders are set for these.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 10),
            ...asNeeded.map(
              (medicine) => _AsNeededMedicineCard(
                medicine: medicine,
                controller: controller,
              ),
            ),
            const SizedBox(height: 22),
          ],
          if (daySections.isEmpty)
            Text(
              'No doses were scheduled in the last 7 days.',
              style: Theme.of(context).textTheme.bodyMedium,
            )
          else
            ...daySections.map(
              (section) => Padding(
                padding: const EdgeInsets.only(bottom: 22),
                child: _MedicineDaySection(
                  section: section,
                  controller: controller,
                ),
              ),
            ),
        ],
      );
    });
  }
}

class _MedicineDoseOccurrence {
  const _MedicineDoseOccurrence({
    required this.medicine,
    required this.dose,
  });

  final MedicineReminderModel medicine;
  final MedicineDoseModel dose;
}

class _MedicineDaySectionData {
  const _MedicineDaySectionData({
    required this.day,
    required this.entries,
  });

  final DateTime day;
  final List<_MedicineDoseOccurrence> entries;
}

List<_MedicineDaySectionData> _buildMedicineDaySections(
  List<MedicineReminderModel> medicines,
) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);

  // The visible days are the past-week history window (for recurring
  // doses) plus any day a specific-date dose actually falls on — which can
  // be in the future, e.g. an injection booked a few days from now.
  final days = <DateTime>{};
  for (var i = 0; i < 7; i++) {
    days.add(today.subtract(Duration(days: i)));
  }
  for (final medicine in medicines) {
    for (final dose in medicine.doses) {
      final specificDate = dose.specificDate;
      if (specificDate != null) {
        days.add(
          DateTime(specificDate.year, specificDate.month, specificDate.day),
        );
      }
    }
  }

  final sections = <_MedicineDaySectionData>[];
  final sortedDays = days.toList()..sort((a, b) => b.compareTo(a));

  for (final day in sortedDays) {
    final entries = <_MedicineDoseOccurrence>[];

    for (final medicine in medicines) {
      final medicineStart = DateTime(
        medicine.createdAt.year,
        medicine.createdAt.month,
        medicine.createdAt.day,
      );
      if (!medicine.isActiveOn(day)) {
        continue;
      }
      for (final dose in medicine.doses) {
        if (dose.isRecurring) {
          // Recurring doses only populate the history window — never
          // before the medicine started, and never a future day that
          // hasn't happened yet.
          if (day.isBefore(medicineStart) || day.isAfter(today)) {
            continue;
          }
          entries.add(_MedicineDoseOccurrence(medicine: medicine, dose: dose));
        } else {
          final specificDate = dose.specificDate;
          if (specificDate == null) continue;
          final doseDay = DateTime(
            specificDate.year,
            specificDate.month,
            specificDate.day,
          );
          if (doseDay == day) {
            entries.add(_MedicineDoseOccurrence(medicine: medicine, dose: dose));
          }
        }
      }
    }

    if (entries.isEmpty) {
      continue;
    }

    entries.sort((a, b) {
      final aMinutes = (a.dose.hour * 60) + a.dose.minute;
      final bMinutes = (b.dose.hour * 60) + b.dose.minute;
      return aMinutes.compareTo(bMinutes);
    });
    sections.add(_MedicineDaySectionData(day: day, entries: entries));
  }

  return sections;
}

class _MedicineDaySection extends StatelessWidget {
  const _MedicineDaySection({
    required this.section,
    required this.controller,
  });

  final _MedicineDaySectionData section;
  final HealthHubController controller;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                AppDateUtils.dayDateLabel(section.day),
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ),
            Obx(() {
              final taken = section.entries.where((entry) {
                return controller.statusForDose(
                      medicineId: entry.medicine.id,
                      doseId: entry.dose.id,
                      date: section.day,
                    ) ==
                    'taken';
              }).length;
              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$taken/${section.entries.length} taken',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w800,
                      ),
                ),
              );
            }),
          ],
        ),
        const SizedBox(height: 10),
        ...section.entries.map(
          (entry) => Obx(() {
            final isTaken = controller.statusForDose(
                  medicineId: entry.medicine.id,
                  doseId: entry.dose.id,
                  date: section.day,
                ) ==
                'taken';
            return _DoseCheckRow(
              medicineName: entry.medicine.name,
              dose: entry.dose,
              isTaken: isTaken,
              onTap: () => controller.toggleDoseTaken(
                medicine: entry.medicine,
                dose: entry.dose,
                date: section.day,
              ),
            );
          }),
        ),
      ],
    );
  }
}

class _MedicineManageCard extends StatelessWidget {
  const _MedicineManageCard({
    required this.medicine,
    required this.controller,
  });

  final MedicineReminderModel medicine;
  final HealthHubController controller;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface.withValues(alpha: medicine.isDiscontinued ? 0.7 : 0.94),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.medication_outlined, color: colors.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      medicine.name,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                    const SizedBox(height: 3),
                    Text('${medicine.form} · ${medicine.dose}'),
                  ],
                ),
              ),
              Obx(
                () => controller.discontinuingMedicineId.value == medicine.id
                    ? const Padding(
                        padding: EdgeInsets.all(8),
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : _EntryMenuButton(
                        leadingActions: [
                          medicine.isDiscontinued
                              ? _MenuAction(
                                  'resume',
                                  'Resume',
                                  () => controller.resumeMedicine(medicine),
                                )
                              : _MenuAction(
                                  'discontinue',
                                  'Discontinue',
                                  () => controller.confirmDiscontinueMedicine(
                                    medicine,
                                  ),
                                ),
                        ],
                        onEdit: () =>
                            _openMedicineEditSheet(context, controller, medicine),
                        onDelete: () =>
                            controller.confirmDeleteMedicine(medicine),
                      ),
              ),
            ],
          ),
          if (medicine.isDiscontinued) ...[
            const SizedBox(height: 10),
            _DiscontinuedBadge(date: medicine.discontinuedAt!),
          ],
          if (medicine.notes.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              medicine.notes,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
            ),
          ],
          if (medicine.imageUrls.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: medicine.imageUrls
                  .take(2)
                  .map(
                    (url) => _MedicineImageThumbnail(
                      imageUrl: url,
                      allImages: medicine.imageUrls,
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }
}

class _DoseCheckRow extends StatelessWidget {
  const _DoseCheckRow({
    required this.medicineName,
    required this.dose,
    required this.isTaken,
    required this.onTap,
  });

  final String medicineName;
  final MedicineDoseModel dose;
  final bool isTaken;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: isTaken
            ? colors.primary.withValues(alpha: 0.1)
            : colors.surfaceContainerHighest.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                _CheckCircle(checked: isTaken),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        medicineName,
                        style:
                            Theme.of(context).textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                      ),
                      Text(
                        '${dose.label} · ${dose.time.format(context)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Text(
                  isTaken ? 'Taken' : 'Not taken',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: isTaken ? colors.primary : colors.outline,
                        fontWeight: FontWeight.w800,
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

class _CheckCircle extends StatelessWidget {
  const _CheckCircle({required this.checked});

  final bool checked;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      width: 26,
      height: 26,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: checked ? colors.primary : Colors.transparent,
        border: Border.all(
          color: checked ? colors.primary : colors.outline,
          width: 2,
        ),
      ),
      child: checked
          ? Icon(Icons.check_rounded, size: 16, color: colors.onPrimary)
          : null,
    );
  }
}

class _DiscontinuedBadge extends StatelessWidget {
  const _DiscontinuedBadge({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: colors.error.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.stop_circle_outlined, size: 14, color: colors.error),
          const SizedBox(width: 6),
          Text(
            'Discontinued ${_dateOnlyLabel(date)}',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: colors.error,
                  fontWeight: FontWeight.w800,
                ),
          ),
        ],
      ),
    );
  }
}

/// Date windows offered on the Vitals and Records tabs. [all] is the default
/// so nothing is hidden until the user actively narrows it — the filter is
/// there to find old entries, not to bury them.
enum _EntryRangePreset { all, week, month, quarter, custom }

extension _EntryRangePresetX on _EntryRangePreset {
  String get label {
    switch (this) {
      case _EntryRangePreset.all:
        return 'All';
      case _EntryRangePreset.week:
        return '7 days';
      case _EntryRangePreset.month:
        return '30 days';
      case _EntryRangePreset.quarter:
        return '3 months';
      case _EntryRangePreset.custom:
        return 'Custom';
    }
  }

  /// Inclusive day range, or null for [all] (meaning "don't filter by date").
  ({DateTime start, DateTime end})? rangeFor(DateTimeRange? custom) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    switch (this) {
      case _EntryRangePreset.all:
        return null;
      case _EntryRangePreset.week:
        return (start: today.subtract(const Duration(days: 6)), end: today);
      case _EntryRangePreset.month:
        return (start: today.subtract(const Duration(days: 29)), end: today);
      case _EntryRangePreset.quarter:
        return (start: today.subtract(const Duration(days: 89)), end: today);
      case _EntryRangePreset.custom:
        if (custom == null) return null;
        return (
          start:
              DateTime(custom.start.year, custom.start.month, custom.start.day),
          end: DateTime(custom.end.year, custom.end.month, custom.end.day),
        );
    }
  }
}

/// Range chips plus an optional type row, shared by the Vitals and Records
/// tabs so both filter the same way.
class _EntryFilterBar extends StatelessWidget {
  const _EntryFilterBar({
    required this.preset,
    required this.customRange,
    required this.onPresetSelected,
    required this.types,
    required this.selectedType,
    required this.onTypeSelected,
    required this.resultCount,
    required this.resultNoun,
    required this.showCount,
  });

  final _EntryRangePreset preset;
  final DateTimeRange? customRange;
  final ValueChanged<_EntryRangePreset> onPresetSelected;
  final List<String> types;
  final String? selectedType;
  final ValueChanged<String?> onTypeSelected;
  final int resultCount;
  final String resultNoun;
  final bool showCount;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: _EntryRangePreset.values
                .map(
                  (value) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _GreenChoiceChip(
                      label: value == _EntryRangePreset.custom &&
                              preset == _EntryRangePreset.custom &&
                              customRange != null
                          ? _historyRangeLabel(
                              customRange!.start,
                              customRange!.end,
                            )
                          : value.label,
                      selected: preset == value,
                      onSelected: (_) => onPresetSelected(value),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        if (types.isNotEmpty) ...[
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: _GreenChoiceChip(
                    label: 'All types',
                    selected: selectedType == null,
                    onSelected: (_) => onTypeSelected(null),
                  ),
                ),
                ...types.map(
                  (type) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _GreenChoiceChip(
                      label: type,
                      selected: selectedType == type,
                      // Tapping the active chip clears it, so there is always
                      // a way back to everything without hunting for "All".
                      onSelected: (_) => onTypeSelected(
                        selectedType == type ? null : type,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (showCount) ...[
          const SizedBox(height: 10),
          Text(
            '$resultCount ${resultCount == 1 ? resultNoun : '${resultNoun}s'}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ],
    );
  }
}

class _VitalsTab extends StatefulWidget {
  const _VitalsTab({required this.controller});

  final HealthHubController controller;

  @override
  State<_VitalsTab> createState() => _VitalsTabState();
}

class _VitalsTabState extends State<_VitalsTab> {
  _EntryRangePreset _preset = _EntryRangePreset.all;
  DateTimeRange? _customRange;
  // null means "every type" — vitals are the one tab where readings pile up
  // fastest, so filtering to a single type is what makes a long history
  // readable (and is what gets shown to a doctor).
  String? _type;

  Future<void> _selectPreset(_EntryRangePreset preset) async {
    if (preset == _EntryRangePreset.custom) {
      final picked = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2020),
        lastDate: DateTime.now(),
        initialDateRange: _customRange,
      );
      if (picked == null) return;
      setState(() {
        _customRange = picked;
        _preset = preset;
      });
      return;
    }
    setState(() => _preset = preset);
  }

  List<VitalReadingModel> get _filtered {
    final range = _preset.rangeFor(_customRange);
    final type = _type;
    return widget.controller.vitals.where((vital) {
      if (type != null && vital.type != type) return false;
      if (range == null) return true;
      final day = DateTime(
        vital.loggedAt.year,
        vital.loggedAt.month,
        vital.loggedAt.day,
      );
      return !day.isBefore(range.start) && !day.isAfter(range.end);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final controller = widget.controller;
      if (controller.vitals.isEmpty && controller.vitalReminders.isEmpty) {
        return Center(
          child: Text(
            'No vitals logged yet.',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        );
      }
      final filtered = _filtered;
      final sections = _buildVitalDaySections(filtered);
      final isFiltering = _preset != _EntryRangePreset.all || _type != null;

      return ListView(
        key: const PageStorageKey('health-hub-vitals'),
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 56),
        children: [
          if (controller.vitalReminders.isNotEmpty) ...[
            Text(
              'Reminders',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 10),
            ...controller.vitalReminders.map(
              (reminder) => _VitalReminderCard(
                reminder: reminder,
                controller: controller,
              ),
            ),
            const SizedBox(height: 22),
          ],
          if (controller.vitals.isNotEmpty) ...[
            _EntryFilterBar(
              preset: _preset,
              customRange: _customRange,
              onPresetSelected: _selectPreset,
              types: controller.vitalTypes,
              selectedType: _type,
              onTypeSelected: (type) => setState(() => _type = type),
              resultCount: filtered.length,
              resultNoun: 'reading',
              showCount: isFiltering,
            ),
            const SizedBox(height: 16),
          ],
          if (sections.isEmpty)
            Text(
              isFiltering
                  ? 'No readings match this filter.'
                  : 'No vitals logged yet.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            )
          else
            ...sections.map(
              (section) => Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: _VitalDaySection(section: section, controller: controller),
              ),
            ),
        ],
      );
    });
  }
}

class _VitalReminderCard extends StatelessWidget {
  const _VitalReminderCard({required this.reminder, required this.controller});

  final VitalReminderModel reminder;
  final HealthHubController controller;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final times = reminder.times
        .map((time) => time.time.format(context))
        .join(', ');
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface
            .withValues(alpha: reminder.isDiscontinued ? 0.7 : 0.94),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.alarm_outlined, color: colors.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      reminder.type,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                    const SizedBox(height: 3),
                    Text('${reminder.daysLabel} · $times'),
                  ],
                ),
              ),
              Obx(
                () => controller.discontinuingVitalReminderId.value ==
                        reminder.id
                    ? const Padding(
                        padding: EdgeInsets.all(8),
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : _EntryMenuButton(
                        leadingActions: [
                          reminder.isDiscontinued
                              ? _MenuAction(
                                  'resume',
                                  'Resume',
                                  () => controller.resumeVitalReminder(
                                    reminder,
                                  ),
                                )
                              : _MenuAction(
                                  'stop',
                                  'Stop reminder',
                                  () => controller
                                      .confirmDiscontinueVitalReminder(
                                    reminder,
                                  ),
                                ),
                        ],
                        onEdit: () => _openVitalReminderEditSheet(
                          context,
                          controller,
                          reminder,
                        ),
                        onDelete: () =>
                            controller.confirmDeleteVitalReminder(reminder),
                      ),
              ),
            ],
          ),
          if (reminder.isDiscontinued) ...[
            const SizedBox(height: 10),
            _DiscontinuedBadge(date: reminder.discontinuedAt!),
          ],
          if (reminder.notes.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              reminder.notes,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
            ),
          ],
        ],
      ),
    );
  }
}

class _VitalDaySectionData {
  const _VitalDaySectionData({required this.day, required this.entries});

  final DateTime day;
  final List<VitalReadingModel> entries;
}

List<_VitalDaySectionData> _buildVitalDaySections(
  List<VitalReadingModel> vitals,
) {
  final groups = <DateTime, List<VitalReadingModel>>{};
  for (final vital in vitals) {
    final day = DateTime(
      vital.loggedAt.year,
      vital.loggedAt.month,
      vital.loggedAt.day,
    );
    groups.putIfAbsent(day, () => <VitalReadingModel>[]).add(vital);
  }
  final sortedDays = groups.keys.toList()..sort((a, b) => b.compareTo(a));
  return sortedDays.map((day) {
    final entries = groups[day]!.toList()
      ..sort((a, b) => b.loggedAt.compareTo(a.loggedAt));
    return _VitalDaySectionData(day: day, entries: entries);
  }).toList();
}

class _VitalDaySection extends StatelessWidget {
  const _VitalDaySection({required this.section, required this.controller});

  final _VitalDaySectionData section;
  final HealthHubController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppDateUtils.dayDateLabel(section.day),
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
        const SizedBox(height: 10),
        ...section.entries.map(
          (vital) => _VitalLogRow(vital: vital, controller: controller),
        ),
      ],
    );
  }
}

class _VitalLogRow extends StatelessWidget {
  const _VitalLogRow({required this.vital, required this.controller});

  final VitalReadingModel vital;
  final HealthHubController controller;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final valueLabel = vital.secondValue.isEmpty
        ? vital.value
        : '${vital.value} / ${vital.secondValue}';
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 54,
            child: Text(
              AppDateUtils.shortTime(vital.loggedAt),
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w800,
                  ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  vital.type,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 2),
                Text(valueLabel, style: Theme.of(context).textTheme.bodyMedium),
                if (vital.notes.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    vital.notes,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                  ),
                ],
              ],
            ),
          ),
          _EntryMenuButton(
            onEdit: () => _openVitalEditSheet(context, controller, vital),
            onDelete: () => controller.confirmDeleteVital(vital),
          ),
        ],
      ),
    );
  }
}

class _AppointmentsTab extends StatelessWidget {
  const _AppointmentsTab({required this.controller});

  final HealthHubController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.appointments.isEmpty &&
          controller.healthReminders.isEmpty) {
        return Center(
          child: Text(
            'No appointments or health reminders yet.',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        );
      }

      final now = DateTime.now();
      final upcoming = controller.appointments
          .where((item) => !item.appointmentAt.isBefore(now))
          .toList()
        ..sort((a, b) => a.appointmentAt.compareTo(b.appointmentAt));
      final past = controller.appointments
          .where((item) => item.appointmentAt.isBefore(now))
          .toList()
        ..sort((a, b) => b.appointmentAt.compareTo(a.appointmentAt));

      return ListView(
        key: const PageStorageKey('health-hub-visits'),
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 56),
        children: [
          if (controller.healthReminders.isNotEmpty) ...[
            Text(
              'Health reminders',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 10),
            ...controller.healthReminders.map(
              (reminder) => _HealthReminderCard(
                reminder: reminder,
                controller: controller,
              ),
            ),
            const SizedBox(height: 22),
          ],
          _AppointmentsSectionHeader(
            icon: Icons.upcoming_outlined,
            label: 'Upcoming',
            count: upcoming.length,
          ),
          const SizedBox(height: 10),
          if (upcoming.isEmpty)
            const _AppointmentsEmptyNote(
              message: 'No upcoming appointments.',
            )
          else
            ...upcoming.map(
              (item) =>
                  _AppointmentTile(appointment: item, controller: controller),
            ),
          const SizedBox(height: 22),
          _AppointmentsSectionHeader(
            icon: Icons.history_rounded,
            label: 'Past',
            count: past.length,
          ),
          const SizedBox(height: 10),
          if (past.isEmpty)
            const _AppointmentsEmptyNote(
              message: 'No past appointments yet.',
            )
          else
            ...past.map(
              (item) =>
                  _AppointmentTile(appointment: item, controller: controller),
            ),
        ],
      );
    });
  }
}

class _AppointmentsSectionHeader extends StatelessWidget {
  const _AppointmentsSectionHeader({
    required this.icon,
    required this.label,
    required this.count,
  });

  final IconData icon;
  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icon, size: 18, color: colors.primary),
        const SizedBox(width: 8),
        Text(
          label,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: colors.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            '$count',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w800,
                ),
          ),
        ),
      ],
    );
  }
}

class _AppointmentsEmptyNote extends StatelessWidget {
  const _AppointmentsEmptyNote({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        message,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
      ),
    );
  }
}

class _AppointmentTile extends StatelessWidget {
  const _AppointmentTile({required this.appointment, required this.controller});

  final DoctorAppointmentModel appointment;
  final HealthHubController controller;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.event_available_outlined,
                  color: colors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  appointment.doctorName,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
              _EntryMenuButton(
                onEdit: () =>
                    _openAppointmentEditSheet(context, controller, appointment),
                onDelete: () => controller.confirmDeleteAppointment(appointment),
              ),
            ],
          ),
          // Below the title rather than beside it — squeezed into the title
          // row the name, the pill and the menu all competed for the same
          // line and long names left the pill no room.
          if (!appointment.isPending) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: _AppointmentStatusPill(status: appointment.status),
            ),
          ],
          const SizedBox(height: 12),
          _RecordFieldRow(
            icon: Icons.event_outlined,
            label: 'Date',
            value: _dateTimeLabel(appointment.appointmentAt),
          ),
          if (appointment.reason.isNotEmpty) ...[
            const SizedBox(height: 8),
            _RecordFieldRow(
              icon: Icons.help_outline_rounded,
              label: 'Reason',
              value: appointment.reason,
            ),
          ],
          if (appointment.notes.isNotEmpty) ...[
            const SizedBox(height: 8),
            _RecordFieldRow(
              icon: Icons.notes_outlined,
              label: 'Notes',
              value: appointment.notes,
            ),
          ],
          const SizedBox(height: 12),
          Obx(() {
            final isMarking =
                controller.markingAppointmentId.value == appointment.id;
            // Only after the visit time has passed — you cannot report on a
            // visit that has not happened yet.
            final canMark = appointment.hasPassed && !isMarking;
            return Row(
              children: [
                Expanded(
                  child: _AppointmentStatusButton(
                    label: 'Attended',
                    icon: appointment.isAttended
                        ? Icons.check_circle_rounded
                        : Icons.check_rounded,
                    selected: appointment.isAttended,
                    color: const Color(0xFF3D5308),
                    onPressed: canMark
                        ? () => controller.markAppointmentStatus(
                              appointment,
                              'attended',
                            )
                        : null,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _AppointmentStatusButton(
                    label: 'Skipped',
                    icon: appointment.isSkipped
                        ? Icons.cancel_rounded
                        : Icons.close_rounded,
                    selected: appointment.isSkipped,
                    color: const Color(0xFFB2442E),
                    onPressed: canMark
                        ? () => controller.markAppointmentStatus(
                              appointment,
                              'skipped',
                            )
                        : null,
                  ),
                ),
              ],
            );
          }),
          if (!appointment.hasPassed) ...[
            const SizedBox(height: 6),
            Text(
              'You can mark this once the visit time has passed.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RecordsTab extends StatefulWidget {
  const _RecordsTab({required this.controller});

  final HealthHubController controller;

  @override
  State<_RecordsTab> createState() => _RecordsTabState();
}

class _RecordsTabState extends State<_RecordsTab> {
  final _searchController = TextEditingController();
  _EntryRangePreset _preset = _EntryRangePreset.all;
  DateTimeRange? _customRange;
  String? _type;
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _selectPreset(_EntryRangePreset preset) async {
    if (preset == _EntryRangePreset.custom) {
      final picked = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2020),
        lastDate: DateTime.now(),
        initialDateRange: _customRange,
      );
      if (picked == null) return;
      setState(() {
        _customRange = picked;
        _preset = preset;
      });
      return;
    }
    setState(() => _preset = preset);
  }

  List<HealthRecordNoteModel> get _filtered {
    final range = _preset.rangeFor(_customRange);
    final type = _type;
    final query = _query.trim().toLowerCase();
    return widget.controller.notes.where((note) {
      if (type != null && note.type != type) return false;
      if (range != null) {
        final day = DateTime(
          note.createdAt.year,
          note.createdAt.month,
          note.createdAt.day,
        );
        if (day.isBefore(range.start) || day.isAfter(range.end)) return false;
      }
      if (query.isEmpty) return true;
      // Records are looked up by what they are called, not by when they were
      // filed, so the title and body carry the search.
      return note.title.toLowerCase().contains(query) ||
          note.body.toLowerCase().contains(query) ||
          note.type.toLowerCase().contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final controller = widget.controller;
      if (controller.notes.isEmpty) {
        return Center(
          child: Text(
            'No doctor notes or reports yet.',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        );
      }
      final filtered = _filtered;
      final sections = _buildRecordDaySections(filtered);
      final isFiltering = _preset != _EntryRangePreset.all ||
          _type != null ||
          _query.trim().isNotEmpty;

      return ListView(
        key: const PageStorageKey('health-hub-records'),
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 56),
        children: [
          TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            onChanged: (value) => setState(() => _query = value),
            decoration: InputDecoration(
              hintText: 'Search records',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                    ),
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
          ),
          const SizedBox(height: 12),
          _EntryFilterBar(
            preset: _preset,
            customRange: _customRange,
            onPresetSelected: _selectPreset,
            types: controller.noteTypes,
            selectedType: _type,
            onTypeSelected: (type) => setState(() => _type = type),
            resultCount: filtered.length,
            resultNoun: 'record',
            showCount: isFiltering,
          ),
          const SizedBox(height: 16),
          if (sections.isEmpty)
            Text(
              'No records match this search.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            )
          else
            ...sections.map(
              (section) => Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child:
                    _RecordDaySection(section: section, controller: controller),
              ),
            ),
        ],
      );
    });
  }
}

class _RecordDaySectionData {
  const _RecordDaySectionData({required this.day, required this.entries});

  final DateTime day;
  final List<HealthRecordNoteModel> entries;
}

List<_RecordDaySectionData> _buildRecordDaySections(
  List<HealthRecordNoteModel> notes,
) {
  final groups = <DateTime, List<HealthRecordNoteModel>>{};
  for (final note in notes) {
    final day = DateTime(
      note.createdAt.year,
      note.createdAt.month,
      note.createdAt.day,
    );
    groups.putIfAbsent(day, () => <HealthRecordNoteModel>[]).add(note);
  }
  final sortedDays = groups.keys.toList()..sort((a, b) => b.compareTo(a));
  return sortedDays.map((day) {
    final entries = groups[day]!.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return _RecordDaySectionData(day: day, entries: entries);
  }).toList();
}

class _RecordDaySection extends StatelessWidget {
  const _RecordDaySection({required this.section, required this.controller});

  final _RecordDaySectionData section;
  final HealthHubController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppDateUtils.dayDateLabel(section.day),
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
        const SizedBox(height: 10),
        ...section.entries.map(
          (note) => _RecordTile(note: note, controller: controller),
        ),
      ],
    );
  }
}

class _RecordTile extends StatelessWidget {
  const _RecordTile({required this.note, required this.controller});

  final HealthRecordNoteModel note;
  final HealthHubController controller;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.folder_copy_outlined,
                  color: colors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  note.title.isEmpty ? note.type : note.title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
              _EntryMenuButton(
                onEdit: () => _openNoteEditSheet(context, controller, note),
                onDelete: () => controller.confirmDeleteNote(note),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _RecordFieldRow(
            icon: Icons.category_outlined,
            label: 'Type',
            value: note.type,
          ),
          const SizedBox(height: 8),
          _RecordFieldRow(
            icon: Icons.schedule_outlined,
            label: 'Time',
            value: AppDateUtils.shortTime(note.createdAt),
          ),
          if (note.body.isNotEmpty) ...[
            const SizedBox(height: 8),
            _RecordFieldRow(
              icon: Icons.notes_outlined,
              label: 'Notes',
              value: note.body,
            ),
          ],
          if (note.attachmentUrls.isNotEmpty) ...[
            const SizedBox(height: 10),
            _RecordFieldRow(
              icon: Icons.attach_file_rounded,
              label: 'Files',
              value: '${note.attachmentUrls.length} attached',
            ),
            const SizedBox(height: 8),
            _AttachmentThumbnailsRow(urls: note.attachmentUrls),
          ],
        ],
      ),
    );
  }
}

class _RecordFieldRow extends StatelessWidget {
  const _RecordFieldRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: colors.primary),
        const SizedBox(width: 8),
        SizedBox(
          width: 60,
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  height: 1.3,
                ),
          ),
        ),
      ],
    );
  }
}

class _AttachmentThumbnailsRow extends StatelessWidget {
  const _AttachmentThumbnailsRow({required this.urls});

  final List<String> urls;

  @override
  Widget build(BuildContext context) {
    final imageUrls =
        urls.where((url) => !_isPdfUrl(url)).toList(growable: false);

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: urls.take(4).map((url) {
        if (_isPdfUrl(url)) {
          return _PdfAttachmentChip(url: url);
        }
        return _MedicineImageThumbnail(imageUrl: url, allImages: imageUrls);
      }).toList(),
    );
  }
}

class _PdfAttachmentChip extends StatelessWidget {
  const _PdfAttachmentChip({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => _openAttachmentUrl(url),
      child: Container(
        width: 64,
        height: 64,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: colors.primary.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.picture_as_pdf_rounded, color: colors.primary),
            const SizedBox(height: 4),
            Text(
              'PDF',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w800,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

bool _isPdfUrl(String url) {
  return url.toLowerCase().split('?').first.endsWith('.pdf');
}

Future<void> _openAttachmentUrl(String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null) {
    return;
  }
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}

class _MedicineImageThumbnail extends StatelessWidget {
  const _MedicineImageThumbnail({
    required this.imageUrl,
    required this.allImages,
  });

  final String imageUrl;
  final List<String> allImages;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _openMedicineImages(context, allImages, imageUrl),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.network(
          imageUrl,
          width: 64,
          height: 64,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Container(
            width: 64,
            height: 64,
            color: Theme.of(context).colorScheme.outlineVariant,
            child: const Icon(Icons.broken_image_outlined),
          ),
        ),
      ),
    );
  }
}

void _openMedicineImages(
  BuildContext context,
  List<String> imageUrls,
  String initialUrl,
) {
  final controller = PageController(
    initialPage: imageUrls.indexOf(initialUrl).clamp(0, imageUrls.length - 1),
  );
  showDialog<void>(
    context: context,
    builder: (_) => Dialog(
      insetPadding: const EdgeInsets.all(18),
      backgroundColor: Colors.transparent,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Container(
          height: MediaQuery.of(context).size.height * 0.62,
          color: Theme.of(context).colorScheme.surface,
          child: Stack(
            children: [
              PageView(
                controller: controller,
                children: imageUrls
                    .map(
                      (url) => InteractiveViewer(
                        child: Image.network(
                          url,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) =>
                              const Center(child: Icon(Icons.broken_image)),
                        ),
                      ),
                    )
                    .toList(),
              ),
              Positioned(
                right: 10,
                top: 10,
                child: IconButton.filledTonal(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

void _openSheet(
  BuildContext context,
  String type,
  HealthHubController controller,
) {
  Widget child;
  switch (type) {
    case 'medicine':
      // A chooser rather than the schedule form directly: "Add medicine" and
      // "Log medicine" used to be separate buttons that looked alike, and
      // nobody could tell which one they wanted.
      child = _MedicineActionSheet(controller: controller);
      break;
    case 'medicine_scheduled':
      controller.clearMedicineDraft();
      child = _MedicineSheet(controller: controller);
      break;
    case 'vital':
      controller.clearVitalDraft();
      child = _VitalSheet(controller: controller);
      break;
    case 'vital_reminder':
      controller.clearVitalReminderDraft();
      child = _VitalReminderSheet(controller: controller);
      break;
    case 'appointment':
      controller.clearAppointmentDraft();
      child = _AppointmentSheet(controller: controller);
      break;
    case 'health_reminder':
      controller.clearHealthReminderDraft();
      child = _HealthReminderSheet(controller: controller);
      break;
    case 'note':
    default:
      controller.clearNoteDraft();
      child = _NoteSheet(controller: controller);
      break;
  }
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => child,
  );
}

void _openMedicineEditSheet(
  BuildContext context,
  HealthHubController controller,
  MedicineReminderModel medicine,
) {
  controller.startEditMedicine(medicine);
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _MedicineSheet(controller: controller),
  );
}

void _openVitalEditSheet(
  BuildContext context,
  HealthHubController controller,
  VitalReadingModel vital,
) {
  controller.startEditVital(vital);
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _VitalSheet(controller: controller),
  );
}

void _openVitalReminderEditSheet(
  BuildContext context,
  HealthHubController controller,
  VitalReminderModel reminder,
) {
  controller.startEditVitalReminder(reminder);
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _VitalReminderSheet(controller: controller),
  );
}

void _openHealthReminderEditSheet(
  BuildContext context,
  HealthHubController controller,
  HealthReminderModel reminder,
) {
  controller.startEditHealthReminder(reminder);
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _HealthReminderSheet(controller: controller),
  );
}

void _openAppointmentEditSheet(
  BuildContext context,
  HealthHubController controller,
  DoctorAppointmentModel appointment,
) {
  controller.startEditAppointment(appointment);
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _AppointmentSheet(controller: controller),
  );
}

void _openNoteEditSheet(
  BuildContext context,
  HealthHubController controller,
  HealthRecordNoteModel note,
) {
  controller.startEditNote(note);
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _NoteSheet(controller: controller),
  );
}

class _MenuAction {
  const _MenuAction(this.value, this.label, this.onTap);

  final String value;
  final String label;
  final VoidCallback onTap;
}

/// A single "more" icon that reveals Edit/Delete (and any [leadingActions])
/// in a dropdown menu, instead of cluttering the row with several icons.
class _EntryMenuButton extends StatelessWidget {
  const _EntryMenuButton({
    required this.onEdit,
    required this.onDelete,
    this.leadingActions = const [],
  });

  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final List<_MenuAction> leadingActions;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final actions = [
      ...leadingActions,
      _MenuAction('edit', 'Edit', onEdit),
      _MenuAction('delete', 'Delete', onDelete),
    ];
    return PopupMenuButton<String>(
      icon: Icon(
        Icons.more_vert_rounded,
        color: colors.onSurfaceVariant,
        size: 20,
      ),
      onSelected: (value) {
        actions.firstWhere((action) => action.value == value).onTap();
      },
      itemBuilder: (_) => actions
          .map(
            (action) => PopupMenuItem(
              value: action.value,
              child: Text(action.label),
            ),
          )
          .toList(),
    );
  }
}

class _GreenChoiceChip extends StatelessWidget {
  const _GreenChoiceChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: onSelected,
      shape: const StadiumBorder(),
      showCheckmark: false,
      side: BorderSide.none,
      backgroundColor: colors.surfaceContainerHighest.withValues(alpha: 0.72),
      selectedColor: const Color(0xFF3D5308),
      labelStyle: TextStyle(
        color: selected ? Colors.white : colors.onSurface,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _MedicineSheet extends StatelessWidget {
  const _MedicineSheet({required this.controller});

  final HealthHubController controller;

  @override
  Widget build(BuildContext context) {
    final isEditing = controller.editingMedicineId.value != null;
    return _HealthSheet(
      title: isEditing ? 'Edit medicine' : 'Add medicine',
      children: [
        TextField(
          controller: controller.medicineNameController,
          decoration: const InputDecoration(
            labelText: 'Medicine name',
            prefixIcon: Icon(Icons.medication_outlined),
          ),
        ),
        const SizedBox(height: 12),
        Obx(
          () => DropdownButtonFormField<String>(
            initialValue: controller.selectedMedicineForm.value,
            decoration: const InputDecoration(labelText: 'Form'),
            items: controller.medicineForms
                .map((item) => DropdownMenuItem(value: item, child: Text(item)))
                .toList(),
            onChanged: (value) {
              if (value != null) controller.selectedMedicineForm.value = value;
            },
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: controller.medicineDoseController,
          decoration: const InputDecoration(
            labelText: 'Dose',
            hintText: '1 tablet, 5 ml, 2 puffs',
            prefixIcon: Icon(Icons.straighten_outlined),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Schedule',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 8),
        Obx(
          () => Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _GreenChoiceChip(
                label: 'Repeats daily',
                selected: !controller.isSpecificDateSchedule.value,
                onSelected: (_) =>
                    controller.setScheduleMode(specificDates: false),
              ),
              _GreenChoiceChip(
                label: 'Specific date(s)',
                selected: controller.isSpecificDateSchedule.value,
                onSelected: (_) =>
                    controller.setScheduleMode(specificDates: true),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Obx(
          () => Text(
            controller.isSpecificDateSchedule.value
                ? 'For a one-off dose, or a few doses on their own dates — like an injection tomorrow and another 24 hours later.'
                : 'Each dose repeats every day at the time you set, until you discontinue this medicine.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  height: 1.3,
                ),
          ),
        ),
        Obx(() {
          if (controller.isSpecificDateSchedule.value) {
            return const SizedBox.shrink();
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16),
              Text(
                'How many times a day?',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 8),
              _FrequencyPresetRow(controller: controller),
            ],
          );
        }),
        const SizedBox(height: 16),
        Obx(
          () => Text(
            controller.isSpecificDateSchedule.value
                ? 'Dose dates and times'
                : 'Dose times',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
        ),
        const SizedBox(height: 8),
        Obx(
          () => controller.draftDoses.isEmpty
              ? Text(
                  controller.isSpecificDateSchedule.value
                      ? 'Tap "+ Add dose" below to add a dose date and time.'
                      : 'Choose how many times a day above to generate dose times.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                )
              : Column(
                  children: controller.draftDoses
                      .asMap()
                      .entries
                      .map(
                        (entry) => _DoseTimeRow(
                          dose: entry.value,
                          doseLabels: controller.doseLabels,
                          showDate: controller.isSpecificDateSchedule.value,
                          onLabelChanged: (label) => controller
                              .updateDraftDoseLabel(entry.key, label),
                          onPickTime: () =>
                              controller.isSpecificDateSchedule.value
                                  ? controller.pickDraftDoseDateTime(
                                      context,
                                      entry.key,
                                    )
                                  : controller.pickDraftDoseTime(
                                      context,
                                      entry.key,
                                    ),
                          onRemove: controller.isSpecificDateSchedule.value
                              ? () => controller.removeDraftDose(entry.key)
                              : null,
                        ),
                      )
                      .toList(),
                ),
        ),
        Obx(() {
          if (!controller.isSpecificDateSchedule.value) {
            return const SizedBox.shrink();
          }
          return Padding(
            padding: const EdgeInsets.only(top: 4),
            child: OutlinedButton.icon(
              onPressed: () => controller.addSpecificDoseDraft(context),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add dose'),
            ),
          );
        }),
        const SizedBox(height: 12),
        _MedicineImagePicker(controller: controller),
        const SizedBox(height: 12),
        TextField(
          controller: controller.medicineNotesController,
          maxLines: 2,
          decoration: const InputDecoration(
            labelText: 'Notes',
            hintText: 'After food, before sleep, doctor instruction',
          ),
        ),
        const SizedBox(height: 16),
        Obx(
          () => _SheetSaveButton(
            label: controller.isSaving.value
                ? 'Saving...'
                : (isEditing ? 'Update medicine' : 'Save medicine'),
            onTap: controller.isSaving.value ? null : controller.saveMedicine,
          ),
        ),
      ],
    );
  }
}

class _FrequencyPresetRow extends StatelessWidget {
  const _FrequencyPresetRow({required this.controller});

  final HealthHubController controller;

  @override
  Widget build(BuildContext context) {
    const options = [
      (times: 1, label: 'Once daily'),
      (times: 2, label: 'Twice daily'),
      (times: 3, label: '3x daily'),
      (times: 4, label: '4x daily'),
    ];
    return Obx(() {
      final selectedCount = controller.draftDoses.length;
      final isCustom = controller.isCustomFrequency.value;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ...options.map(
                (option) => _GreenChoiceChip(
                  label: option.label,
                  selected: !isCustom && selectedCount == option.times,
                  onSelected: (_) =>
                      controller.applyFrequencyPreset(option.times),
                ),
              ),
              _GreenChoiceChip(
                label: 'Custom',
                selected: isCustom,
                onSelected: (_) => controller.enableCustomFrequency(),
              ),
            ],
          ),
          if (isCustom) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller.customDoseCountController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Times per day',
                      hintText: 'e.g. 5',
                    ),
                    onSubmitted: (_) => controller.applyCustomFrequency(),
                  ),
                ),
                const SizedBox(width: 10),
                FilledButton(
                  onPressed: controller.applyCustomFrequency,
                  child: const Text('Set'),
                ),
              ],
            ),
          ],
        ],
      );
    });
  }
}

class _DoseTimeRow extends StatelessWidget {
  const _DoseTimeRow({
    required this.dose,
    required this.doseLabels,
    required this.onLabelChanged,
    required this.onPickTime,
    this.showDate = false,
    this.onRemove,
  });

  final MedicineDoseModel dose;
  final List<String> doseLabels;
  final ValueChanged<String> onLabelChanged;
  final VoidCallback onPickTime;
  final bool showDate;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        children: [
          Expanded(
            child: DropdownButtonFormField<String>(
              initialValue: dose.label,
              isDense: true,
              decoration: const InputDecoration(
                labelText: 'Label',
                border: InputBorder.none,
              ),
              items: doseLabels
                  .map(
                    (item) => DropdownMenuItem(value: item, child: Text(item)),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) onLabelChanged(value);
              },
            ),
          ),
          const SizedBox(width: 6),
          TextButton.icon(
            onPressed: onPickTime,
            icon: Icon(
              showDate ? Icons.event_outlined : Icons.schedule_outlined,
            ),
            label: Text(
              showDate && dose.specificDate != null
                  ? '${_shortDate(dose.specificDate!)}, ${dose.time.format(context)}'
                  : dose.time.format(context),
            ),
          ),
          if (onRemove != null)
            IconButton(
              onPressed: onRemove,
              icon: Icon(Icons.close_rounded, color: colors.error, size: 20),
              tooltip: 'Remove',
            ),
        ],
      ),
    );
  }

  static String _shortDate(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${date.day} ${months[date.month - 1]}';
  }
}

class _MedicineImagePicker extends StatelessWidget {
  const _MedicineImagePicker({required this.controller});

  final HealthHubController controller;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Obx(() {
      final paths = controller.selectedMedicineImagePaths;
      final canAdd = paths.length < 2;
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: colors.surfaceContainerHighest.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: colors.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.photo_camera_outlined, color: colors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Medicine images (${paths.length}/2)',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                ...paths.map(
                  (path) => _LocalMedicineImagePreview(
                    path: path,
                    onRemove: () => controller.removeMedicineImage(path),
                  ),
                ),
                _AddMedicineImageButton(
                  icon: Icons.photo_camera_outlined,
                  label: 'Camera',
                  enabled: canAdd,
                  onTap: () => controller.pickMedicineImage(ImageSource.camera),
                ),
                _AddMedicineImageButton(
                  icon: Icons.photo_library_outlined,
                  label: 'Gallery',
                  enabled: canAdd,
                  onTap: () =>
                      controller.pickMedicineImage(ImageSource.gallery),
                ),
              ],
            ),
          ],
        ),
      );
    });
  }
}

class _LocalMedicineImagePreview extends StatelessWidget {
  const _LocalMedicineImagePreview({
    required this.path,
    required this.onRemove,
  });

  final String path;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Image.file(
            File(path),
            width: 74,
            height: 74,
            fit: BoxFit.cover,
          ),
        ),
        Positioned(
          right: 2,
          top: 2,
          child: GestureDetector(
            onTap: onRemove,
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.62),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.close_rounded,
                color: Colors.white,
                size: 15,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AddMedicineImageButton extends StatelessWidget {
  const _AddMedicineImageButton({
    required this.icon,
    required this.label,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 92,
        height: 74,
        decoration: BoxDecoration(
          color: colors.surface.withValues(alpha: enabled ? 0.92 : 0.46),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: colors.outlineVariant),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: enabled ? colors.primary : colors.outline),
            const SizedBox(height: 4),
            Text(
              label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: enabled ? colors.primary : colors.outline,
                    fontWeight: FontWeight.w800,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VitalSheet extends StatelessWidget {
  const _VitalSheet({required this.controller});

  final HealthHubController controller;

  @override
  Widget build(BuildContext context) {
    final isEditing = controller.editingVitalId.value != null;
    return _HealthSheet(
      title: isEditing ? 'Edit vital reading' : 'Add vital reading',
      children: [
        Obx(
          () => DropdownButtonFormField<String>(
            initialValue: controller.selectedVitalType.value,
            decoration: const InputDecoration(labelText: 'Reading type'),
            items: controller.vitalTypes
                .map((item) => DropdownMenuItem(value: item, child: Text(item)))
                .toList(),
            onChanged: (value) {
              if (value != null) controller.selectedVitalType.value = value;
            },
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'When?',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 8),
        Obx(
          () => Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _GreenChoiceChip(
                label: 'Now',
                selected: !controller.useManualVitalTime.value,
                onSelected: (_) => controller.setUseManualVitalTime(false),
              ),
              _GreenChoiceChip(
                label: 'Pick date & time',
                selected: controller.useManualVitalTime.value,
                onSelected: (_) async {
                  controller.setUseManualVitalTime(true);
                  await controller.pickManualVitalDateTime(context);
                  if (controller.manualVitalLoggedAt.value == null) {
                    controller.setUseManualVitalTime(false);
                  }
                },
              ),
            ],
          ),
        ),
        Obx(() {
          final selected = controller.manualVitalLoggedAt.value;
          if (!controller.useManualVitalTime.value || selected == null) {
            return const SizedBox.shrink();
          }
          return Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _dateTimeLabel(selected),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          );
        }),
        const SizedBox(height: 12),
        TextField(
          controller: controller.vitalValueController,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Main value',
            hintText: '120, 98, 5.8, 70',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: controller.vitalSecondValueController,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Second value',
            hintText: '80 for BP, optional for others',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: controller.vitalNotesController,
          maxLines: 2,
          decoration: const InputDecoration(labelText: 'Notes'),
        ),
        const SizedBox(height: 16),
        Obx(
          () => _SheetSaveButton(
            label: controller.isSaving.value
                ? 'Saving...'
                : (isEditing ? 'Update reading' : 'Save reading'),
            onTap: controller.isSaving.value ? null : controller.saveVital,
          ),
        ),
      ],
    );
  }
}

class _VitalReminderSheet extends StatelessWidget {
  const _VitalReminderSheet({required this.controller});

  final HealthHubController controller;

  @override
  Widget build(BuildContext context) {
    const dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final isEditing = controller.editingVitalReminderId.value != null;
    return _HealthSheet(
      title: isEditing ? 'Edit vital reminder' : 'Set vital reminder',
      children: [
        Obx(
          () => DropdownButtonFormField<String>(
            initialValue: controller.selectedVitalReminderType.value,
            decoration: const InputDecoration(labelText: 'Reading type'),
            items: controller.vitalTypes
                .map((item) => DropdownMenuItem(value: item, child: Text(item)))
                .toList(),
            onChanged: (value) {
              if (value != null) {
                controller.selectedVitalReminderType.value = value;
              }
            },
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Which days?',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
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
              final selected =
                  controller.draftVitalReminderDays.contains(weekday);
              return _DayChip(
                label: dayNames[index],
                selected: selected,
                onTap: () => controller.toggleDraftVitalReminderDay(weekday),
              );
            }),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'What time(s)?',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 8),
        Obx(
          () => controller.draftVitalReminderTimes.isEmpty
              ? Text(
                  'Add a time you want to be reminded, e.g. after every meal.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                )
              : Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: controller.draftVitalReminderTimes
                      .map(
                        (time) => _VitalReminderTimeChip(
                          time: time,
                          onRemove: () => controller
                              .removeDraftVitalReminderTime(time.id),
                        ),
                      )
                      .toList(),
                ),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () => controller.addDraftVitalReminderTime(context),
          icon: const Icon(Icons.add_alarm_outlined),
          label: const Text('Add time'),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: controller.vitalReminderNotesController,
          maxLines: 2,
          decoration: const InputDecoration(
            labelText: 'Notes',
            hintText: 'After every meal, doctor instruction',
          ),
        ),
        const SizedBox(height: 16),
        Obx(
          () => _SheetSaveButton(
            label: controller.isSaving.value
                ? 'Saving...'
                : (isEditing ? 'Update reminder' : 'Save reminder'),
            onTap: controller.isSaving.value
                ? null
                : controller.saveVitalReminder,
          ),
        ),
      ],
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({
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
    return Material(
      color: selected
          ? const Color(0xFF3D5308)
          : colors.surfaceContainerHighest.withValues(alpha: 0.72),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: selected ? Colors.white : colors.onSurface,
                  fontWeight: FontWeight.w800,
                ),
          ),
        ),
      ),
    );
  }
}

class _VitalReminderTimeChip extends StatelessWidget {
  const _VitalReminderTimeChip({required this.time, required this.onRemove});

  final VitalReminderTimeModel time;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.only(left: 12, right: 6, top: 6, bottom: 6),
      decoration: BoxDecoration(
        color: colors.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            time.time.format(context),
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(width: 4),
          InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: onRemove,
            child: Icon(Icons.close_rounded, size: 16, color: colors.primary),
          ),
        ],
      ),
    );
  }
}

class _AppointmentSheet extends StatelessWidget {
  const _AppointmentSheet({required this.controller});

  final HealthHubController controller;

  @override
  Widget build(BuildContext context) {
    final isEditing = controller.editingAppointmentId.value != null;
    return _HealthSheet(
      title: isEditing ? 'Edit appointment' : 'Add appointment',
      children: [
        TextField(
          controller: controller.doctorNameController,
          decoration: const InputDecoration(
            labelText: 'Doctor name',
            prefixIcon: Icon(Icons.medical_services_outlined),
          ),
        ),
        const SizedBox(height: 12),
        Obx(
          () => ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event_outlined),
            title: const Text('Appointment date and time'),
            subtitle: Text(
              controller.selectedAppointmentAt.value == null
                  ? 'Select date and time'
                  : _dateTimeLabel(controller.selectedAppointmentAt.value!),
            ),
            onTap: () => controller.pickAppointmentDateTime(context),
          ),
        ),
        TextField(
          controller: controller.appointmentReasonController,
          decoration: const InputDecoration(labelText: 'Reason'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: controller.appointmentNotesController,
          maxLines: 2,
          decoration: const InputDecoration(labelText: 'Notes'),
        ),
        const SizedBox(height: 16),
        Obx(
          () => _SheetSaveButton(
            label: controller.isSaving.value
                ? 'Saving...'
                : (isEditing ? 'Update appointment' : 'Save appointment'),
            onTap:
                controller.isSaving.value ? null : controller.saveAppointment,
          ),
        ),
      ],
    );
  }
}

class _NoteSheet extends StatelessWidget {
  const _NoteSheet({required this.controller});

  final HealthHubController controller;

  @override
  Widget build(BuildContext context) {
    final isEditing = controller.editingNoteId.value != null;
    return _HealthSheet(
      title: isEditing ? 'Edit note or report' : 'Add note or report',
      children: [
        Obx(
          () => DropdownButtonFormField<String>(
            initialValue: controller.selectedNoteType.value,
            decoration: const InputDecoration(labelText: 'Type'),
            items: controller.noteTypes
                .map((item) => DropdownMenuItem(value: item, child: Text(item)))
                .toList(),
            onChanged: (value) {
              if (value != null) controller.selectedNoteType.value = value;
            },
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: controller.noteTitleController,
          decoration: const InputDecoration(labelText: 'Title'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: controller.noteBodyController,
          maxLines: 4,
          decoration: const InputDecoration(
            labelText: 'Details',
            hintText: 'Doctor recommendation, lab result notes, instructions',
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'When?',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 8),
        Obx(
          () => Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _GreenChoiceChip(
                label: 'Now',
                selected: !controller.useManualNoteTime.value,
                onSelected: (_) => controller.setUseManualNoteTime(false),
              ),
              _GreenChoiceChip(
                label: 'Pick date & time',
                selected: controller.useManualNoteTime.value,
                onSelected: (_) async {
                  controller.setUseManualNoteTime(true);
                  await controller.pickManualNoteDateTime(context);
                  if (controller.manualNoteLoggedAt.value == null) {
                    controller.setUseManualNoteTime(false);
                  }
                },
              ),
            ],
          ),
        ),
        Obx(() {
          final selected = controller.manualNoteLoggedAt.value;
          if (!controller.useManualNoteTime.value || selected == null) {
            return const SizedBox.shrink();
          }
          return Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _dateTimeLabel(selected),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          );
        }),
        const SizedBox(height: 12),
        _NoteAttachmentPicker(controller: controller),
        const SizedBox(height: 16),
        Obx(
          () => _SheetSaveButton(
            label: controller.isSaving.value
                ? 'Saving...'
                : (isEditing ? 'Update record' : 'Save record'),
            onTap: controller.isSaving.value ? null : controller.saveNote,
          ),
        ),
      ],
    );
  }
}

class _NoteAttachmentPicker extends StatelessWidget {
  const _NoteAttachmentPicker({required this.controller});

  final HealthHubController controller;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Obx(() {
      final paths = controller.selectedNoteAttachmentPaths;
      final canAdd = controller.canAddMoreNoteAttachments;
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: colors.surfaceContainerHighest.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: colors.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.attach_file_rounded, color: colors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Attachments (${paths.length}/${HealthHubController.maxNoteAttachments})',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Photos or PDF documents, up to ${HealthHubController.maxNoteAttachments}.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                ...paths.map(
                  (path) => _LocalNoteAttachmentPreview(
                    path: path,
                    onRemove: () => controller.removeNoteAttachment(path),
                  ),
                ),
                _AddMedicineImageButton(
                  icon: Icons.photo_camera_outlined,
                  label: 'Camera',
                  enabled: canAdd,
                  onTap: () => controller.pickNoteImage(ImageSource.camera),
                ),
                _AddMedicineImageButton(
                  icon: Icons.photo_library_outlined,
                  label: 'Gallery',
                  enabled: canAdd,
                  onTap: () => controller.pickNoteImage(ImageSource.gallery),
                ),
                _AddMedicineImageButton(
                  icon: Icons.picture_as_pdf_outlined,
                  label: 'PDF',
                  enabled: canAdd,
                  onTap: controller.pickNoteDocument,
                ),
              ],
            ),
          ],
        ),
      );
    });
  }
}

class _LocalNoteAttachmentPreview extends StatelessWidget {
  const _LocalNoteAttachmentPreview({
    required this.path,
    required this.onRemove,
  });

  final String path;
  final VoidCallback onRemove;

  bool get _isPdf => path.toLowerCase().endsWith('.pdf');

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: _isPdf
              ? Container(
                  width: 74,
                  height: 74,
                  padding: const EdgeInsets.all(6),
                  color: colors.primary.withValues(alpha: 0.12),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.picture_as_pdf_rounded,
                        color: colors.primary,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        path.split('/').last,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ],
                  ),
                )
              : Image.file(
                  File(path),
                  width: 74,
                  height: 74,
                  fit: BoxFit.cover,
                ),
        ),
        Positioned(
          right: 2,
          top: 2,
          child: GestureDetector(
            onTap: onRemove,
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.62),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.close_rounded,
                color: Colors.white,
                size: 15,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _HealthSheet extends StatelessWidget {
  const _HealthSheet({
    required this.title,
    required this.children,
  });

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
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
              // Fixed, non-scrolling header. Keeping the drag handle and
              // title outside the scrollable body means dragging on them
              // always dismisses the sheet — inside a SingleChildScrollView
              // that gesture gets captured as a scroll instead once the
              // content is tall enough to scroll.
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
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
                    Text(
                      title,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: children,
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

class _SheetSaveButton extends StatelessWidget {
  const _SheetSaveButton({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: onTap,
        child: Text(label),
      ),
    );
  }
}

void _openMedicineHistorySheet(
  BuildContext context,
  HealthHubController controller,
) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _MedicineHistorySheet(controller: controller),
  );
}

enum _HistoryRangePreset { today, yesterday, week, month, custom }

class _MedicineHistorySheet extends StatefulWidget {
  const _MedicineHistorySheet({required this.controller});

  final HealthHubController controller;

  @override
  State<_MedicineHistorySheet> createState() => _MedicineHistorySheetState();
}

class _MedicineHistorySheetState extends State<_MedicineHistorySheet> {
  _HistoryRangePreset _preset = _HistoryRangePreset.today;
  DateTimeRange? _customRange;
  late Future<List<MedicineIntakeLogModel>> _logsFuture;

  @override
  void initState() {
    super.initState();
    _logsFuture = _load();
  }

  ({DateTime start, DateTime end}) _activeRange() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    switch (_preset) {
      case _HistoryRangePreset.yesterday:
        final yesterday = today.subtract(const Duration(days: 1));
        return (start: yesterday, end: yesterday);
      case _HistoryRangePreset.week:
        return (start: today.subtract(const Duration(days: 6)), end: today);
      case _HistoryRangePreset.month:
        return (start: today.subtract(const Duration(days: 29)), end: today);
      case _HistoryRangePreset.custom:
        final custom = _customRange;
        if (custom == null) {
          return (start: today, end: today);
        }
        return (
          start: DateTime(custom.start.year, custom.start.month, custom.start.day),
          end: DateTime(custom.end.year, custom.end.month, custom.end.day),
        );
      case _HistoryRangePreset.today:
        return (start: today, end: today);
    }
  }

  Future<List<MedicineIntakeLogModel>> _load() {
    final range = _activeRange();
    return widget.controller.loadIntakeLogs(start: range.start, end: range.end);
  }

  Future<void> _selectPreset(_HistoryRangePreset preset) async {
    if (preset == _HistoryRangePreset.custom) {
      final picked = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2020),
        lastDate: DateTime.now(),
        initialDateRange: _customRange,
      );
      if (picked == null) {
        return;
      }
      setState(() {
        _customRange = picked;
        _preset = preset;
        _logsFuture = _load();
      });
      return;
    }
    setState(() {
      _preset = preset;
      _logsFuture = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final range = _activeRange();

    return FractionallySizedBox(
      heightFactor: 0.86,
      child: Container(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          border: Border.all(color: colors.outlineVariant),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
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
                    Icon(Icons.query_stats_rounded, color: colors.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Medicine history',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Get.back<void>(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  _historyRangeLabel(range.start, range.end),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 14),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _HistoryFilterChip(
                        label: 'Today',
                        selected: _preset == _HistoryRangePreset.today,
                        onTap: () => _selectPreset(_HistoryRangePreset.today),
                      ),
                      _HistoryFilterChip(
                        label: 'Yesterday',
                        selected: _preset == _HistoryRangePreset.yesterday,
                        onTap: () =>
                            _selectPreset(_HistoryRangePreset.yesterday),
                      ),
                      _HistoryFilterChip(
                        label: '7 days',
                        selected: _preset == _HistoryRangePreset.week,
                        onTap: () => _selectPreset(_HistoryRangePreset.week),
                      ),
                      _HistoryFilterChip(
                        label: '30 days',
                        selected: _preset == _HistoryRangePreset.month,
                        onTap: () => _selectPreset(_HistoryRangePreset.month),
                      ),
                      _HistoryFilterChip(
                        label: 'Custom',
                        selected: _preset == _HistoryRangePreset.custom,
                        onTap: () => _selectPreset(_HistoryRangePreset.custom),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: FutureBuilder<List<MedicineIntakeLogModel>>(
                    future: _logsFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final logs = snapshot.data ?? const <MedicineIntakeLogModel>[];
                      return Obx(() {
                        final stats = _MedicineHistoryStats.from(
                          medicines: widget.controller.scheduledMedicines,
                          logs: logs,
                          start: range.start,
                          end: range.end,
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
                                  child: Text(
                                    'No medicines were scheduled in this date range.',
                                    style: Theme.of(context).textTheme.bodyMedium,
                                  ),
                                )
                              else ...[
                                _HeroAdherenceCard(stats: stats),
                                const SizedBox(height: 16),
                                Text(
                                  'By medicine',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w800),
                                ),
                                const SizedBox(height: 10),
                                ...stats.perMedicine.map(
                                  (detail) =>
                                      _MedicineHistoryDetailTile(detail: detail),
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

class _HistoryFilterChip extends StatelessWidget {
  const _HistoryFilterChip({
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
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        selectedColor: colors.primary,
        labelStyle: TextStyle(
          color: selected ? colors.onPrimary : colors.onSurface,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _HeroAdherenceCard extends StatelessWidget {
  const _HeroAdherenceCard({required this.stats});

  final _MedicineHistoryStats stats;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.primary,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Icon(Icons.medication_outlined, color: colors.onPrimary, size: 30),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Doses taken',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: colors.onPrimary.withValues(alpha: 0.86),
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${stats.adherencePercent}%',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: colors.onPrimary,
                        fontWeight: FontWeight.w900,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${stats.totalTaken} taken / ${stats.totalScheduled} scheduled',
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

class _MedicineHistoryDetailTile extends StatelessWidget {
  const _MedicineHistoryDetailTile({required this.detail});

  final _MedicineHistoryDetail detail;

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
      child: Row(
        children: [
          Icon(Icons.medication_outlined, color: colors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              detail.name,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
          ),
          Text(
            '${detail.taken}/${detail.scheduled} · ${detail.percent}%',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w900,
                ),
          ),
        ],
      ),
    );
  }
}

class _MedicineHistoryStats {
  const _MedicineHistoryStats({
    required this.totalScheduled,
    required this.totalTaken,
    required this.perMedicine,
  });

  final int totalScheduled;
  final int totalTaken;
  final List<_MedicineHistoryDetail> perMedicine;

  int get adherencePercent =>
      totalScheduled == 0 ? 0 : ((totalTaken / totalScheduled) * 100).round();

  factory _MedicineHistoryStats.from({
    required List<MedicineReminderModel> medicines,
    required List<MedicineIntakeLogModel> logs,
    required DateTime start,
    required DateTime end,
  }) {
    final takenKeys = logs
        .where((log) => log.isTaken)
        .map((log) => _historyLogKey(log.medicineId, log.doseId, log.logDate))
        .toSet();

    var totalScheduled = 0;
    var totalTaken = 0;
    final details = <_MedicineHistoryDetail>[];

    for (final medicine in medicines) {
      if (medicine.doses.isEmpty) {
        continue;
      }
      final medicineStart = DateTime(
        medicine.createdAt.year,
        medicine.createdAt.month,
        medicine.createdAt.day,
      );
      final rangeStart = medicineStart.isAfter(start) ? medicineStart : start;
      if (rangeStart.isAfter(end)) {
        continue;
      }

      var rangeEnd = DateTime(end.year, end.month, end.day);
      final discontinuedAt = medicine.discontinuedAt;
      if (discontinuedAt != null) {
        final discontinuedDay =
            DateTime(discontinuedAt.year, discontinuedAt.month, discontinuedAt.day);
        if (discontinuedDay.isBefore(rangeEnd)) {
          rangeEnd = discontinuedDay;
        }
      }
      if (rangeStart.isAfter(rangeEnd)) {
        continue;
      }

      final days = <DateTime>[];
      var cursor = DateTime(rangeStart.year, rangeStart.month, rangeStart.day);
      while (!cursor.isAfter(rangeEnd)) {
        days.add(cursor);
        cursor = cursor.add(const Duration(days: 1));
      }
      if (days.isEmpty) {
        continue;
      }

      var medicineScheduled = 0;
      var medicineTaken = 0;
      for (final dose in medicine.doses) {
        for (final day in days) {
          medicineScheduled++;
          if (takenKeys.contains(_historyLogKey(medicine.id, dose.id, day))) {
            medicineTaken++;
          }
        }
      }

      totalScheduled += medicineScheduled;
      totalTaken += medicineTaken;
      details.add(
        _MedicineHistoryDetail(
          name: medicine.name,
          scheduled: medicineScheduled,
          taken: medicineTaken,
        ),
      );
    }

    details.sort((a, b) => b.taken.compareTo(a.taken));
    return _MedicineHistoryStats(
      totalScheduled: totalScheduled,
      totalTaken: totalTaken,
      perMedicine: details,
    );
  }
}

class _MedicineHistoryDetail {
  const _MedicineHistoryDetail({
    required this.name,
    required this.scheduled,
    required this.taken,
  });

  final String name;
  final int scheduled;
  final int taken;

  int get percent => scheduled == 0 ? 0 : ((taken / scheduled) * 100).round();
}

String _historyLogKey(String medicineId, String doseId, DateTime date) {
  final day = DateTime(date.year, date.month, date.day);
  return '$medicineId|$doseId|${day.toIso8601String()}';
}

String _historyRangeLabel(DateTime start, DateTime end) {
  if (start.year == end.year && start.month == end.month && start.day == end.day) {
    return _dateOnlyLabel(start);
  }
  return '${_dateOnlyLabel(start)} to ${_dateOnlyLabel(end)}';
}

String _dateOnlyLabel(DateTime value) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${value.day} ${months[value.month - 1]} ${value.year}';
}

String _dateTimeLabel(DateTime value) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final hour = value.hour % 12 == 0 ? 12 : value.hour % 12;
  final minute = value.minute.toString().padLeft(2, '0');
  final amPm = value.hour >= 12 ? 'PM' : 'AM';
  return '${value.day} ${months[value.month - 1]} ${value.year}, $hour:$minute $amPm';
}

/// Create/edit sheet for a general health reminder — an operation, test,
/// therapy session or follow-up. Either a one-off event on a date, or a
/// weekly repeat like the vital reminder.
class _HealthReminderSheet extends StatelessWidget {
  const _HealthReminderSheet({required this.controller});

  final HealthHubController controller;

  @override
  Widget build(BuildContext context) {
    const dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final isEditing = controller.editingHealthReminderId.value != null;

    return _HealthSheet(
      title: isEditing ? 'Edit health reminder' : 'Set health reminder',
      children: [
        TextField(
          controller: controller.healthReminderTitleController,
          decoration: const InputDecoration(
            labelText: 'What is it?',
            hintText: 'Knee surgery, blood test, physio session',
            prefixIcon: Icon(Icons.medical_information_outlined),
          ),
        ),
        const SizedBox(height: 12),
        Obx(
          () => DropdownButtonFormField<String>(
            initialValue: controller.selectedHealthReminderCategory.value,
            decoration: const InputDecoration(labelText: 'Type'),
            items: controller.healthReminderCategories
                .map((item) => DropdownMenuItem(value: item, child: Text(item)))
                .toList(),
            onChanged: (value) {
              if (value != null) {
                controller.selectedHealthReminderCategory.value = value;
              }
            },
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'When?',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 8),
        Obx(
          () => Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _GreenChoiceChip(
                label: 'One-off date',
                selected: controller.isHealthReminderOneOff.value,
                onSelected: (_) =>
                    controller.isHealthReminderOneOff.value = true,
              ),
              _GreenChoiceChip(
                label: 'Repeats weekly',
                selected: !controller.isHealthReminderOneOff.value,
                onSelected: (_) =>
                    controller.isHealthReminderOneOff.value = false,
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Obx(() {
          if (!controller.isHealthReminderOneOff.value) {
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: List.generate(7, (index) {
                final weekday = index + 1;
                return _DayChip(
                  label: dayNames[index],
                  selected:
                      controller.draftHealthReminderDays.contains(weekday),
                  onTap: () => controller.toggleDraftHealthReminderDay(weekday),
                );
              }),
            );
          }
          final date = controller.healthReminderDate.value;
          return OutlinedButton.icon(
            onPressed: () => controller.pickHealthReminderDate(context),
            icon: const Icon(Icons.event_outlined),
            label: Text(date == null ? 'Pick the date' : _dateOnlyLabel(date)),
          );
        }),
        const SizedBox(height: 18),
        Text(
          'Remind me at',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 8),
        Obx(
          () => controller.draftHealthReminderTimes.isEmpty
              ? Text(
                  'Add at least one time to be reminded.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                )
              : Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: controller.draftHealthReminderTimes
                      .map(
                        (time) => _VitalReminderTimeChip(
                          time: time,
                          onRemove: () => controller
                              .removeDraftHealthReminderTime(time.id),
                        ),
                      )
                      .toList(),
                ),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () => controller.addDraftHealthReminderTime(context),
          icon: const Icon(Icons.add_alarm_outlined),
          label: const Text('Add time'),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: controller.healthReminderNotesController,
          maxLines: 2,
          decoration: const InputDecoration(
            labelText: 'Notes',
            hintText: 'Hospital name, fasting instructions, what to bring',
          ),
        ),
        const SizedBox(height: 16),
        Obx(
          () => _SheetSaveButton(
            label: controller.isSaving.value
                ? 'Saving...'
                : (isEditing ? 'Update reminder' : 'Save reminder'),
            onTap: controller.isSaving.value
                ? null
                : controller.saveHealthReminder,
          ),
        ),
      ],
    );
  }
}

class _HealthReminderCard extends StatelessWidget {
  const _HealthReminderCard({required this.reminder, required this.controller});

  final HealthReminderModel reminder;
  final HealthHubController controller;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final times =
        reminder.times.map((time) => time.time.format(context)).join(', ');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface
            .withValues(alpha: reminder.isDiscontinued ? 0.7 : 0.94),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.medical_information_outlined,
                  color: colors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      reminder.title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                    const SizedBox(height: 3),
                    Text('${reminder.category} · ${reminder.scheduleLabel}'),
                    if (times.isNotEmpty)
                      Text(
                        times,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                      ),
                  ],
                ),
              ),
              Obx(
                () => controller.togglingHealthReminderId.value == reminder.id
                    ? const Padding(
                        padding: EdgeInsets.all(8),
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : _EntryMenuButton(
                        leadingActions: [
                          reminder.isDiscontinued
                              ? _MenuAction(
                                  'resume',
                                  'Resume',
                                  () => controller.setHealthReminderStopped(
                                    reminder,
                                    stopped: false,
                                  ),
                                )
                              : _MenuAction(
                                  'stop',
                                  'Stop reminder',
                                  () => controller.setHealthReminderStopped(
                                    reminder,
                                    stopped: true,
                                  ),
                                ),
                        ],
                        onEdit: () => _openHealthReminderEditSheet(
                          context,
                          controller,
                          reminder,
                        ),
                        onDelete: () =>
                            controller.confirmDeleteHealthReminder(reminder),
                      ),
              ),
            ],
          ),
          if (reminder.isDiscontinued) ...[
            const SizedBox(height: 10),
            _DiscontinuedBadge(date: reminder.discontinuedAt!),
          ],
          if (reminder.notes.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              reminder.notes,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Manage-medicines sheet: edit, discontinue, resume or delete without
/// scrolling past a week of dose checklists to reach them.
Future<void> _openManageMedicinesSheet(
  BuildContext context,
  HealthHubController controller,
) {
  final colors = Theme.of(context).colorScheme;

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) {
      return FractionallySizedBox(
        heightFactor: 0.85,
        child: Container(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            border: Border.all(color: colors.outlineVariant),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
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
                              'Your medicines',
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                          ),
                          IconButton(
                            onPressed: () => Get.back<void>(),
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Edit, discontinue, resume or delete a medicine.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                      ),
                      const SizedBox(height: 14),
                    ],
                  ),
                ),
                Expanded(
                  child: Obx(
                    () => controller.scheduledMedicines.isEmpty
                        ? Center(
                            child: Text(
                              'No medicines yet.',
                              style: Theme.of(context).textTheme.bodyLarge,
                            ),
                          )
                        : ListView(
                            padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
                            physics: const BouncingScrollPhysics(),
                            children: controller.scheduledMedicines
                                .map(
                                  (medicine) => _MedicineManageCard(
                                    medicine: medicine,
                                    controller: controller,
                                  ),
                                )
                                .toList(),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// Shows whether a past visit was attended or skipped.
/// Attended / Skipped choice. The chosen one fills solid in its own colour
/// while the other stays a plain outline, so the current state is readable
/// from the buttons themselves rather than only from the pill above.
class _AppointmentStatusButton extends StatelessWidget {
  const _AppointmentStatusButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.color,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final Color color;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    if (selected) {
      return FilledButton.icon(
        onPressed: onPressed,
        icon: Icon(icon),
        label: Text(label),
        style: FilledButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          // Keep the fill even while disabled — a past visit that is already
          // marked must still look marked, not greyed out.
          disabledBackgroundColor: color.withValues(alpha: 0.55),
          disabledForegroundColor: Colors.white,
          textStyle: const TextStyle(fontWeight: FontWeight.w800),
        ),
      );
    }
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon),
      label: Text(label),
    );
  }
}

class _AppointmentStatusPill extends StatelessWidget {
  const _AppointmentStatusPill({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final isAttended = status == 'attended';
    final color =
        isAttended ? const Color(0xFF3D5308) : const Color(0xFFB2442E);

    return Container(
      margin: const EdgeInsets.only(right: 4),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isAttended ? Icons.check_circle_rounded : Icons.cancel_rounded,
            size: 14,
            color: color,
          ),
          const SizedBox(width: 5),
          Text(
            isAttended ? 'Attended' : 'Skipped',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w800,
                ),
          ),
        ],
      ),
    );
  }
}

Future<void> _openLogMedicineSheet(
  BuildContext context,
  HealthHubController controller,
) {
  final colors = Theme.of(context).colorScheme;

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) {
      return Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            border: Border.all(color: colors.outlineVariant),
          ),
          child: SafeArea(
            top: false,
            child: _LogMedicineSheet(controller: controller),
          ),
        ),
      );
    },
  );
}

/// Quick entry for a dose taken outside any schedule — a painkiller, a one-off
/// injection. Optimised for speed: name (autocompleting from what has been
/// logged before), when, and why.
class _LogMedicineSheet extends StatefulWidget {
  const _LogMedicineSheet({required this.controller});

  final HealthHubController controller;

  @override
  State<_LogMedicineSheet> createState() => _LogMedicineSheetState();
}

class _LogMedicineSheetState extends State<_LogMedicineSheet> {
  final _nameController = TextEditingController();
  final _doseController = TextEditingController();
  final _noteController = TextEditingController();
  String _form = 'Tablet';
  DateTime _takenAt = DateTime.now();

  @override
  void dispose() {
    _nameController.dispose();
    _doseController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickTakenAt() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _takenAt,
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now,
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_takenAt),
    );
    if (time == null || !mounted) return;
    setState(() {
      _takenAt =
          DateTime(date.year, date.month, date.day, time.hour, time.minute);
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final names = widget.controller.asNeededMedicineNames;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 22),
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
          Text(
            'Log medicine',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 4),
          Text(
            'For something taken as needed — a painkiller, an injection. '
            'No reminder is set for these.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 18),
          // Autocomplete rather than a plain field: reusing the same spelling
          // is what makes "taken 11 times this month" countable at all.
          Autocomplete<String>(
            optionsBuilder: (value) {
              final query = value.text.trim().toLowerCase();
              if (query.isEmpty) return names;
              return names.where(
                (name) => name.toLowerCase().contains(query),
              );
            },
            onSelected: (value) => _nameController.text = value,
            fieldViewBuilder: (context, textController, focusNode, onSubmit) {
              // Autocomplete owns its controller, so mirror it into ours.
              textController.addListener(
                () => _nameController.text = textController.text,
              );
              return TextField(
                controller: textController,
                focusNode: focusNode,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Medicine name',
                  hintText: 'e.g. Panadol',
                  border: OutlineInputBorder(),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _form,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Form',
                    border: OutlineInputBorder(),
                  ),
                  items: widget.controller.medicineForms
                      .map(
                        (form) => DropdownMenuItem(
                          value: form,
                          child: Text(form),
                        ),
                      )
                      .toList(),
                  onChanged: (value) =>
                      setState(() => _form = value ?? _form),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _doseController,
                  decoration: const InputDecoration(
                    labelText: 'Dose',
                    hintText: 'e.g. 500mg',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _pickTakenAt,
            icon: const Icon(Icons.schedule_rounded),
            label: Text('Taken at ${_dateTimeLabel(_takenAt)}'),
          ),
          const SizedBox(height: 18),
          Text(
            'Why did you take it?',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: widget.controller.asNeededReasons
                .map(
                  (reason) => _GreenChoiceChip(
                    label: reason,
                    selected:
                        _noteController.text.trim().toLowerCase() ==
                            reason.toLowerCase(),
                    onSelected: (_) => setState(() {
                      // Tapping the active chip clears it, so a wrong tap is
                      // undone without reaching for the keyboard.
                      _noteController.text =
                          _noteController.text.trim().toLowerCase() ==
                                  reason.toLowerCase()
                              ? ''
                              : reason;
                    }),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _noteController,
            maxLines: 2,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Note',
              hintText: 'e.g. headache after work',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 20),
          Obx(
            () => SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: widget.controller.isLoggingAsNeeded.value
                    ? null
                    : () => widget.controller.logAsNeededDose(
                          name: _nameController.text,
                          form: _form,
                          dose: _doseController.text,
                          note: _noteController.text,
                          takenAt: _takenAt,
                        ),
                child: widget.controller.isLoggingAsNeeded.value
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Save log'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One as-needed medicine, summarised by how often it was needed rather than
/// by a taken/missed checklist — for these the clinically useful number is
/// frequency, which is also what a doctor reads off the exported history.
class _AsNeededMedicineCard extends StatelessWidget {
  const _AsNeededMedicineCard({
    required this.medicine,
    required this.controller,
  });

  final MedicineReminderModel medicine;
  final HealthHubController controller;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final month = controller.asNeededCountFor(medicine.id);
    final week = controller.asNeededCountFor(medicine.id, days: 7);

    return Container(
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
              Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.healing_outlined, color: colors.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      medicine.name,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        if (medicine.dose.isNotEmpty) medicine.dose,
                        medicine.form,
                      ].join(' · '),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () =>
                    _openAsNeededHistorySheet(context, controller, medicine),
                child: const Text('History'),
              ),
              // Deleting the medicine removes every dose logged against it,
              // which is why it lives behind a menu rather than next to the
              // per-entry delete inside the history sheet.
              IconButton(
                tooltip: 'Delete',
                icon: const Icon(Icons.delete_outline_rounded),
                onPressed: () => controller.confirmDeleteMedicine(medicine),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _AsNeededStat(label: 'Last 7 days', value: '$week'),
              const SizedBox(width: 10),
              _AsNeededStat(label: 'Last 30 days', value: '$month'),
            ],
          ),
        ],
      ),
    );
  }
}

class _AsNeededStat extends StatelessWidget {
  const _AsNeededStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        decoration: BoxDecoration(
          color: colors.surfaceContainerHighest.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$value ${value == '1' ? 'time' : 'times'}',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _openAsNeededHistorySheet(
  BuildContext context,
  HealthHubController controller,
  MedicineReminderModel medicine,
) {
  final colors = Theme.of(context).colorScheme;

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) {
      return FractionallySizedBox(
        heightFactor: 0.85,
        child: Container(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            border: Border.all(color: colors.outlineVariant),
          ),
          child: SafeArea(
            top: false,
            child: Obx(() {
              final logs = controller.asNeededLogsFor(medicine.id);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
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
                        Text(
                          medicine.name,
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${logs.length} ${logs.length == 1 ? 'dose' : 'doses'} logged',
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                        ),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                  Expanded(
                    child: logs.isEmpty
                        ? Center(
                            child: Text(
                              'Nothing logged yet.',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
                            itemCount: logs.length,
                            itemBuilder: (context, index) {
                              final log = logs[index];
                              return ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: Icon(
                                  Icons.check_circle_rounded,
                                  color: colors.primary,
                                ),
                                title: Text(
                                  _dateTimeLabel(log.takenAt ?? log.createdAt),
                                ),
                                subtitle: log.note.isEmpty
                                    ? null
                                    : Text(log.note),
                                trailing: IconButton(
                                  icon: const Icon(Icons.delete_outline_rounded),
                                  onPressed: () => controller
                                      .confirmDeleteAsNeededLog(log),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              );
            }),
          ),
        ),
      );
    },
  );
}

/// Asks which kind of medicine entry this is before showing either form.
///
/// Scheduled medicines and as-needed doses are genuinely different things —
/// one sets dose times and fires reminders, the other records something
/// already taken — but as two similarly worded buttons they were
/// indistinguishable. Stating the difference here, once, removes the guess.
class _MedicineActionSheet extends StatelessWidget {
  const _MedicineActionSheet({required this.controller});

  final HealthHubController controller;

  @override
  Widget build(BuildContext context) {
    return _HealthSheet(
      title: 'Add medicine',
      children: [
        Text(
          'Which of these do you need?',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
        const SizedBox(height: 16),
        _MedicineActionCard(
            icon: Icons.alarm_rounded,
            title: 'Medicine I take regularly',
            subtitle:
                'Set the dose times and get a reminder for each one. Shows in '
                'your daily checklist.',
          onTap: () {
            Navigator.of(context).pop();
            _openSheet(context, 'medicine_scheduled', controller);
          },
        ),
        const SizedBox(height: 12),
        _MedicineActionCard(
          icon: Icons.healing_outlined,
          title: 'Log a dose I just took',
          subtitle:
              'For something taken as needed — a painkiller, an injection. '
              'No reminders are set.',
          onTap: () {
            Navigator.of(context).pop();
            _openLogMedicineSheet(context, controller);
          },
        ),
      ],
    );
  }
}

class _MedicineActionCard extends StatelessWidget {
  const _MedicineActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Ink(
          decoration: BoxDecoration(
            color: colors.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: colors.primary.withValues(alpha: 0.20)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.primary,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: colors.onPrimary),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                            height: 1.35,
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Icon(Icons.chevron_right_rounded, color: colors.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}
