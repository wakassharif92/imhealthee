import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../data/models/connection_model.dart';
import '../../../data/models/food_entry_model.dart';
import '../../../data/models/sharing_preferences_model.dart';
import '../../../data/models/step_entry_model.dart';
import '../controllers/social_controller.dart';
import '../../steps/utils/steps_analytics.dart';

class ConnectionsView extends GetView<SocialController> {
  const ConnectionsView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: controller.emailController,
            keyboardType: TextInputType.emailAddress,
            onChanged: controller.searchUsers,
            decoration: InputDecoration(
              labelText: 'Find people by email',
              hintText: 'name@example.com',
              prefixIcon: const Icon(Icons.mail_outline_rounded),
              suffixIcon: controller.isSearching.value
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : controller.emailController.text.trim().isEmpty
                      ? null
                      : IconButton(
                          onPressed: () {
                            controller.emailController.clear();
                            controller.searchUsers('');
                          },
                          icon: const Icon(Icons.close_rounded),
                        ),
            ),
          ),
          const SizedBox(height: 16),
          if (controller.searchResults.isNotEmpty)
            _SectionCard(
              title: 'Search Results',
              child: Column(
                children: controller.searchResults
                    .map(
                      (user) => _UserSearchTile(
                        name: user.name,
                        email: user.email,
                        isSending: controller.isSendingInvitation.value,
                        onInvite: () => controller.sendInvitation(user),
                      ),
                    )
                    .toList(),
              ),
            )
          else if (controller.emailController.text.trim().isNotEmpty &&
              !controller.isSearching.value)
            const _HintCard(
              message:
                  'No user found with that email yet. Ask them to sign in first so they appear here.',
            ),
          const SizedBox(height: 20),
          _PeopleTabs(controller: controller),
          const SizedBox(height: 16),
          _ConnectionSection(
            title: _tabTitleFor(controller.selectedPeopleTab.value),
            items: controller.visiblePeopleConnections,
            emptyMessage: _emptyMessageFor(controller.selectedPeopleTab.value),
            builder: (connection) => _buildConnectionTile(
              context: context,
              controller: controller,
              connection: connection,
            ),
          ),
        ],
      ),
    );
  }
}

String _tabTitleFor(String value) {
  switch (value) {
    case 'invited':
      return 'Invited';
    case 'connected':
      return 'Connected';
    case 'received':
    default:
      return 'Received';
  }
}

String _emptyMessageFor(String value) {
  switch (value) {
    case 'invited':
      return 'Your sent invitations will appear here.';
    case 'connected':
      return 'Accepted connections will appear here.';
    case 'received':
    default:
      return 'New invitations sent to you will appear here.';
  }
}

Widget _buildConnectionTile({
  required BuildContext context,
  required SocialController controller,
  required ConnectionModel connection,
}) {
  switch (controller.selectedPeopleTab.value) {
    case 'invited':
      return _ConnectionTile(
        name: controller.displayNameForConnection(connection),
        email: controller.displayEmailForConnection(connection),
        trailing: _StatusPill(
          label: 'Pending',
          color: Theme.of(context).colorScheme.primary,
        ),
      );
    case 'connected':
      return _ConnectionTile(
        name: controller.displayNameForConnection(connection),
        email: controller.displayEmailForConnection(connection),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Sharing settings',
              onPressed: () => _showSharingSettingsSheet(
                context: context,
                controller: controller,
                connection: connection,
              ),
              icon: const Icon(Icons.tune_rounded),
            ),
            IconButton(
              onPressed: () => _showConnectionHistory(
                context: context,
                controller: controller,
                connection: connection,
              ),
              icon: const Icon(Icons.arrow_forward_ios_rounded),
            ),
          ],
        ),
        bottom: _ConnectedStepsSummary(
          controller: controller,
          connection: connection,
        ),
      );
    case 'received':
    default:
      return _ConnectionTile(
        name: controller.displayNameForConnection(connection),
        email: controller.displayEmailForConnection(connection),
        trailing: FilledButton.tonal(
          style: FilledButton.styleFrom(
            shape: const StadiumBorder(),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            textStyle: Theme.of(context).textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
          ),
          onPressed: controller.pendingConnectionActionId.value == connection.id
              ? null
              : () => controller.acceptInvitation(connection),
          child: controller.pendingConnectionActionId.value == connection.id
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Accept'),
        ),
      );
  }
}

class _ConnectionSection extends StatelessWidget {
  const _ConnectionSection({
    required this.title,
    required this.items,
    required this.emptyMessage,
    required this.builder,
  });

  final String title;
  final List<ConnectionModel> items;
  final String emptyMessage;
  final Widget Function(ConnectionModel connection) builder;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: title,
      child: items.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                emptyMessage,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            )
          : Column(
              children: items.map(builder).toList(),
            ),
    );
  }
}

class _PeopleTabs extends StatelessWidget {
  const _PeopleTabs({required this.controller});

  final SocialController controller;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _PeopleTabButton(
              label: 'Received',
              isActive: controller.selectedPeopleTab.value == 'received',
              onTap: () => controller.selectedPeopleTab.value = 'received',
            ),
            const SizedBox(width: 10),
            _PeopleTabButton(
              label: 'Connected',
              isActive: controller.selectedPeopleTab.value == 'connected',
              onTap: () => controller.selectedPeopleTab.value = 'connected',
            ),
            const SizedBox(width: 10),
            _PeopleTabButton(
              label: 'Invited',
              isActive: controller.selectedPeopleTab.value == 'invited',
              onTap: () => controller.selectedPeopleTab.value = 'invited',
            ),
          ],
        ),
      ),
    );
  }
}

class _PeopleTabButton extends StatelessWidget {
  const _PeopleTabButton({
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
    const inactiveFill = Color(0xFFF8FAF6);
    return Material(
      color: isActive ? activeColor : inactiveFill,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          constraints: const BoxConstraints(minWidth: 96),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color:
                  isActive ? activeColor : activeColor.withValues(alpha: 0.7),
            ),
          ),
          child: Center(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: isActive ? Colors.white : activeColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.child,
  });

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surface.withValues(alpha: 0.86),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _HintCard extends StatelessWidget {
  const _HintCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Text(
        message,
        style: Theme.of(context).textTheme.bodyMedium,
      ),
    );
  }
}

class _UserSearchTile extends StatelessWidget {
  const _UserSearchTile({
    required this.name,
    required this.email,
    required this.isSending,
    required this.onInvite,
  });

  final String name;
  final String email;
  final bool isSending;
  final VoidCallback onInvite;

  @override
  Widget build(BuildContext context) {
    return _ConnectionTile(
      name: name,
      email: email,
      trailing: FilledButton(
        onPressed: isSending ? null : onInvite,
        child: isSending
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Text('Invite'),
      ),
    );
  }
}

class _ConnectionTile extends StatelessWidget {
  const _ConnectionTile({
    required this.name,
    required this.email,
    required this.trailing,
    this.bottom,
  });

  final String name;
  final String email;
  final Widget trailing;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: colors.surfaceContainerHighest.withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: colors.primary.withValues(alpha: 0.12),
                  child: Text(
                    name.isEmpty ? '?' : name.characters.first.toUpperCase(),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        email,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                trailing,
              ],
            ),
            if (bottom != null) ...[
              const SizedBox(height: 12),
              bottom!,
            ],
          ],
        ),
      ),
    );
  }
}

class _ConnectedStepsSummary extends StatelessWidget {
  const _ConnectedStepsSummary({
    required this.controller,
    required this.connection,
  });

  final SocialController controller;
  final ConnectionModel connection;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return FutureBuilder<SocialStepsSnapshot>(
      future: controller.loadStepsForConnection(connection),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colors.surface.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Center(
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          );
        }

        if (snapshot.hasError) {
          return Text(
            '${snapshot.error}',
            style: Theme.of(context).textTheme.bodySmall,
          );
        }

        final steps = snapshot.data ??
            const SocialStepsSnapshot(
              todaySteps: 0,
              caloriesBurned: 0,
              history: <StepEntryModel>[],
              groups: <SocialProfileStepsGroup>[],
            );

        return InkWell(
          onTap: () => _showConnectionStepsSheet(
            context: context,
            controller: controller,
            connection: connection,
            snapshot: steps,
          ),
          borderRadius: BorderRadius.circular(18),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colors.surface.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _MiniMetric(
                    label: 'Today steps',
                    value: '${steps.todaySteps}',
                  ),
                ),
                Expanded(
                  child: _MiniMetric(
                    label: 'Calories burned',
                    value: '${steps.caloriesBurned} kcal',
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: colors.primary,
                  size: 18,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MiniMetric extends StatelessWidget {
  const _MiniMetric({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
      ],
    );
  }
}

class _SocialRangePill extends StatelessWidget {
  const _SocialRangePill({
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

class _SocialStepsBarChart extends StatelessWidget {
  const _SocialStepsBarChart({
    required this.points,
    required this.color,
  });

  final List<StepChartPoint> points;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final maxValue =
        points.map((point) => point.value).reduce((a, b) => a > b ? a : b);
    final safeMax = maxValue == 0 ? 1 : maxValue;

    return SizedBox(
      height: 220,
      child: Row(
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
                            heightFactor: point.value / safeMax,
                            child: Container(
                              decoration: BoxDecoration(
                                color: color,
                                borderRadius: BorderRadius.circular(999),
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
      ),
    );
  }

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

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

Future<void> _showSharingSettingsSheet({
  required BuildContext context,
  required SocialController controller,
  required ConnectionModel connection,
}) {
  final userName = controller.displayNameForConnection(connection);

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) {
      return FutureBuilder<Set<String>>(
        future: controller.loadMySharingPreferences(connection),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const SizedBox(
              height: 240,
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final initial = snapshot.data ?? SharingCategories.defaults;
          return _SharingSettingsSheetBody(
            userName: userName,
            initialCategories: initial,
            controller: controller,
            connection: connection,
          );
        },
      );
    },
  );
}

class _SharingSettingsSheetBody extends StatefulWidget {
  const _SharingSettingsSheetBody({
    required this.userName,
    required this.initialCategories,
    required this.controller,
    required this.connection,
  });

  final String userName;
  final Set<String> initialCategories;
  final SocialController controller;
  final ConnectionModel connection;

  @override
  State<_SharingSettingsSheetBody> createState() =>
      _SharingSettingsSheetBodyState();
}

class _SharingSettingsSheetBodyState
    extends State<_SharingSettingsSheetBody> {
  late final Set<String> _selected = {...widget.initialCategories};

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    // A plain SingleChildScrollView inside an isScrollControlled sheet leaves
    // the sheet's drag-to-dismiss gesture and the list's scroll gesture
    // competing for the same drag: scrolling would snap the sheet shut or
    // leave it jittering, and it became hard to close deliberately.
    // DraggableScrollableSheet owns both gestures and hands the scroll view
    // its controller, so a drag scrolls the content until it reaches the top
    // and only then starts moving the sheet.
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: DraggableScrollableSheet(
        initialChildSize: 0.72,
        minChildSize: 0.45,
        maxChildSize: 0.92,
        expand: false,
        builder: (context, scrollController) => Container(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              controller: scrollController,
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 22),
              child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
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
                  'Sharing settings',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 4),
                Text(
                  'Choose what ${widget.userName} can see of yours.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                ),
                const SizedBox(height: 12),
                ...SharingCategories.all.map(
                  (category) => CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    value: _selected.contains(category),
                    title: Text(SharingCategories.labelFor(category)),
                    onChanged: (value) {
                      setState(() {
                        if (value == true) {
                          _selected.add(category);
                        } else {
                          _selected.remove(category);
                        }
                      });
                    },
                  ),
                ),
                const SizedBox(height: 12),
                Obx(
                  () => SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: widget.controller.isSavingSharingPreferences.value
                          ? null
                          : () async {
                              await widget.controller.saveSharingPreferences(
                                connection: widget.connection,
                                categories: _selected,
                              );
                              if (context.mounted) {
                                Navigator.of(context).pop();
                              }
                            },
                      child: widget.controller.isSavingSharingPreferences.value
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Save'),
                    ),
                  ),
                ),
              ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> _showConnectionHistory({
  required BuildContext context,
  required SocialController controller,
  required ConnectionModel connection,
}) {
  final userName = controller.displayNameForConnection(connection);

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) {
      return FractionallySizedBox(
        heightFactor: 0.88,
        child: SafeArea(
          top: false,
          child: Container(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(32)),
            ),
            child: FutureBuilder<List<FoodEntryModel>>(
              future: controller.loadHistoryForConnection(connection),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        '${snapshot.error}',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                final items = snapshot.data ?? const <FoodEntryModel>[];
                if (items.isEmpty) {
                  return EmptyState(
                    title: 'No food logs yet',
                    message: '$userName has not added any food logs yet.',
                    icon: Icons.restaurant_outlined,
                  );
                }

                return Padding(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 44,
                          height: 5,
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.outlineVariant,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        "$userName's food history",
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Everything they have logged so far.',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 18),
                      Expanded(
                        child: ListView.separated(
                          itemCount: items.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 14),
                          itemBuilder: (_, index) => _HistoryFoodCard(
                            entry: items[index],
                            profileName: controller.profileNameForConnection(
                              connection,
                              items[index].profileId,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      );
    },
  );
}

Future<void> _showConnectionStepsSheet({
  required BuildContext context,
  required SocialController controller,
  required ConnectionModel connection,
  required SocialStepsSnapshot snapshot,
}) {
  final userName = controller.displayNameForConnection(connection);
  final selectedRange = ValueNotifier<StepsRange>(StepsRange.weekly);

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) {
      return FractionallySizedBox(
        heightFactor: 0.82,
        child: SafeArea(
          top: false,
          child: Container(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(32)),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 5,
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.outlineVariant,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    "$userName's steps",
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Today: ${snapshot.todaySteps} steps • ${snapshot.caloriesBurned} kcal',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 18),
                  ValueListenableBuilder<StepsRange>(
                    valueListenable: selectedRange,
                    builder: (context, range, _) {
                      return Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: StepsRange.values
                                    .map(
                                      (item) => Padding(
                                        padding:
                                            const EdgeInsets.only(right: 10),
                                        child: _SocialRangePill(
                                          label:
                                              StepsAnalytics.rangeLabel(item),
                                          isActive: item == range,
                                          onTap: () =>
                                              selectedRange.value = item,
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                            ),
                            const SizedBox(height: 16),
                            if (snapshot.groups.isEmpty)
                              const Expanded(
                                child: Center(
                                  child: Text('No shared step history yet.'),
                                ),
                              )
                            else
                              Expanded(
                                child: ListView.separated(
                                  itemCount: snapshot.groups.length,
                                  separatorBuilder: (_, __) =>
                                      const SizedBox(height: 18),
                                  itemBuilder: (_, index) {
                                    final group = snapshot.groups[index];
                                    final points = controller.chartPointsFor(
                                      history: group.history,
                                      range: range,
                                    );
                                    final current =
                                        points.isEmpty ? 0 : points.last.value;
                                    final previous = points.length < 2
                                        ? 0
                                        : points[points.length - 2].value;
                                    final difference = current - previous;
                                    final percent = previous == 0
                                        ? 100
                                        : ((difference.abs() / previous) * 100)
                                            .round();
                                    final direction =
                                        difference >= 0 ? 'up' : 'down';

                                    return Container(
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .surfaceContainerHighest
                                            .withValues(alpha: 0.55),
                                        borderRadius: BorderRadius.circular(22),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '${group.profileName} steps',
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleMedium
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w700,
                                                ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            'Today: ${group.todaySteps} steps • ${group.caloriesBurned} kcal',
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodyMedium,
                                          ),
                                          const SizedBox(height: 14),
                                          if (points.isEmpty)
                                            const Text(
                                              'No step history yet.',
                                            )
                                          else ...[
                                            _SocialStepsBarChart(
                                              points: points,
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .primary,
                                            ),
                                            const SizedBox(height: 12),
                                            Text(
                                              '$percent% $direction vs previous ${StepsAnalytics.rangeNoun(range)}',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodyMedium,
                                            ),
                                          ],
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _HistoryFoodCard extends StatelessWidget {
  const _HistoryFoodCard({
    required this.entry,
    required this.profileName,
  });

  final FoodEntryModel entry;
  final String profileName;

  bool get _hasImage => entry.imageUrl != null && entry.imageUrl!.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final description = entry.displayText;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _HistoryLeadingPreview(entry: entry),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: colors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    profileName,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        description.isEmpty
                            ? (_hasImage
                                ? 'Photo food log'
                                : entry.isDrink
                                    ? 'Drink log entry'
                                    : 'Food log entry')
                            : description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  height: 1.2,
                                ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      AppDateUtils.shortTime(entry.createdAt),
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  AppDateUtils.dayDateLabel(entry.createdAt),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      AppDateUtils.foodLogPeriodLabel(entry.createdAt),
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

class _HistoryLeadingPreview extends StatelessWidget {
  const _HistoryLeadingPreview({required this.entry});

  final FoodEntryModel entry;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(20),
      ),
      clipBehavior: Clip.antiAlias,
      child: entry.imageUrl != null && entry.imageUrl!.isNotEmpty
          ? Image.network(
              entry.imageUrl!,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) =>
                  _HistoryFallbackPreview(entry: entry),
            )
          : _HistoryFallbackPreview(entry: entry),
    );
  }
}

class _HistoryFallbackPreview extends StatelessWidget {
  const _HistoryFallbackPreview({required this.entry});

  final FoodEntryModel entry;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              entry.isDrink
                  ? Icons.local_drink_rounded
                  : Icons.restaurant_menu_rounded,
              color: colors.primary,
              size: 22,
            ),
            const SizedBox(height: 6),
            Text(
              AppDateUtils.foodLogPeriodLabel(entry.createdAt),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
