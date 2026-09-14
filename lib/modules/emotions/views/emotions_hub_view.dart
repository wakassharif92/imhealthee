import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/widgets/app_gradient_background.dart';
import '../../../core/widgets/app_loader.dart';
import '../../../core/widgets/hero_page_title.dart';
import '../../../data/models/emotion_check_in_model.dart';
import '../controllers/emotions_controller.dart';

class EmotionsHubView extends GetView<EmotionsController> {
  const EmotionsHubView({Key? key}) : super(key: key);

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
                  _ResetButton(controller: controller),
                ],
              ),
              const SizedBox(height: 18),
              const HeroPageTitle(
                lineOne: 'Check your',
                lineTwoPrefix: 'inner',
                highlightWord: 'Weather',
              ),
              const SizedBox(height: 18),
              _EmotionCheckInCard(controller: controller),
              const SizedBox(height: 18),
              Text(
                'History',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
              ),
              const SizedBox(height: 10),
              Obx(
                () => controller.isLoading.value
                    ? const AppLoader()
                    : controller.checkIns.isEmpty
                        ? const _EmptyEmotionHistory()
                        : Column(
                            children: controller.checkIns
                                .map((item) => _EmotionHistoryCard(item: item))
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

class _ResetButton extends StatelessWidget {
  const _ResetButton({required this.controller});

  final EmotionsController controller;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: controller.clearDraft,
      icon: const Icon(Icons.refresh_rounded),
      label: const Text('Reset'),
    );
  }
}

class _EmotionCheckInCard extends StatelessWidget {
  const _EmotionCheckInCard({required this.controller});

  final EmotionsController controller;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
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
              Icon(Icons.favorite_border_rounded, color: colors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'How are you feeling?',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Obx(
            () => Wrap(
              spacing: 8,
              runSpacing: 8,
              children: controller.emotions
                  .map(
                    (emotion) => ChoiceChip(
                      label: Text(emotion),
                      selected: controller.selectedEmotion.value == emotion,
                      selectedColor: colors.primary,
                      labelStyle: TextStyle(
                        color: controller.selectedEmotion.value == emotion
                            ? colors.onPrimary
                            : colors.onSurface,
                        fontWeight: FontWeight.w800,
                      ),
                      onSelected: (_) {
                        controller.selectedEmotion.value = emotion;
                        controller.aiAdvice.value = '';
                      },
                    ),
                  )
                  .toList(),
            ),
          ),
          const SizedBox(height: 14),
          Obx(
            () => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Intensity: ${controller.intensity.value.round()}/10',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                Slider(
                  value: controller.intensity.value,
                  min: 1,
                  max: 10,
                  divisions: 9,
                  label: '${controller.intensity.value.round()}',
                  onChanged: (value) {
                    controller.intensity.value = value;
                    controller.aiAdvice.value = '';
                  },
                ),
              ],
            ),
          ),
          TextField(
            controller: controller.reasonController,
            maxLines: 3,
            onChanged: (_) => controller.aiAdvice.value = '',
            decoration: const InputDecoration(
              labelText: 'Want to tell me why?',
              hintText: 'What happened, what triggered it, or leave it blank',
            ),
          ),
          const SizedBox(height: 12),
          Obx(
            () => Column(
              children: [
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: controller.isSubmitting.value
                        ? null
                        : () => _askAtomAiWithDialog(context, controller),
                    icon: const Icon(Icons.auto_awesome_rounded),
                    label: Text(
                      controller.isSubmitting.value
                          ? 'Thinking...'
                          : 'Ask AI',
                    ),
                  ),
                ),
                if (controller.aiAdvice.value.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHighest
                          .withValues(alpha: 0.84),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text(controller.aiAdvice.value),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: controller.isSubmitting.value
                          ? null
                          : controller.saveCheckIn,
                      icon: const Icon(Icons.bookmark_add_outlined),
                      label: const Text('Save check-in'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmotionHistoryCard extends StatefulWidget {
  const _EmotionHistoryCard({required this.item});

  final EmotionCheckInModel item;

  @override
  State<_EmotionHistoryCard> createState() => _EmotionHistoryCardState();
}

class _EmotionHistoryCardState extends State<_EmotionHistoryCard> {
  // Collapsed by default: the AI reply runs to a full paragraph, and a list of
  // them turned the history into a wall of text you had to scroll past to find
  // the entry you wanted.
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(_emotionIcon(item.emotion), color: colors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '${item.emotion} · ${item.intensity}/10',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _dateLabel(item.createdAt),
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: colors.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  Text(
                    _timeLabel(item.createdAt),
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                  ),
                ],
              ),
            ],
          ),
          if (item.reason.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(item.reason),
          ],
          if (item.aiAdvice.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => setState(() => _expanded = !_expanded),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      size: 16,
                      color: colors.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _expanded ? 'Atom AI' : 'Read what Atom AI said',
                        style:
                            Theme.of(context).textTheme.labelMedium?.copyWith(
                                  color: colors.primary,
                                  fontWeight: FontWeight.w800,
                                ),
                      ),
                    ),
                    AnimatedRotation(
                      turns: _expanded ? 0.5 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 20,
                        color: colors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: _expanded
                  ? Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        item.aiAdvice,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              height: 1.4,
                            ),
                      ),
                    )
                  : const SizedBox(width: double.infinity),
            ),
          ],
        ],
      ),
    );
  }
}

class _EmptyEmotionHistory extends StatelessWidget {
  const _EmptyEmotionHistory();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: const Text('No emotion check-ins yet.'),
    );
  }
}

IconData _emotionIcon(String emotion) {
  final lower = emotion.toLowerCase();
  if (lower.contains('angry')) return Icons.local_fire_department_outlined;
  if (lower.contains('anxious') || lower.contains('stress')) {
    return Icons.air_rounded;
  }
  if (lower.contains('happy') || lower.contains('grateful')) {
    return Icons.wb_sunny_outlined;
  }
  if (lower.contains('tired')) return Icons.bedtime_outlined;
  return Icons.favorite_border_rounded;
}

String _dateLabel(DateTime date) {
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
  return '${date.day} ${months[date.month - 1]}';
}

String _timeLabel(DateTime date) {
  final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
  final minute = date.minute.toString().padLeft(2, '0');
  return '$hour:$minute ${date.hour < 12 ? 'AM' : 'PM'}';
}

/// Runs the AI request behind a blocking dialog that narrates the wait.
///
/// The dialog owns the request rather than racing it: an earlier version
/// started the call first and let an Obx close the dialog when it settled,
/// which stranded the user on "Getting started…" forever whenever the request
/// failed fast — the close signal fired before the dialog existed, and the
/// dialog is deliberately not dismissible.
Future<void> _askAtomAiWithDialog(
  BuildContext context,
  EmotionsController controller,
) {
  return Get.dialog<void>(
    _AskAtomAiDialog(controller: controller),
    barrierDismissible: false,
  );
}

class _AskAtomAiDialog extends StatefulWidget {
  const _AskAtomAiDialog({required this.controller});

  final EmotionsController controller;

  @override
  State<_AskAtomAiDialog> createState() => _AskAtomAiDialogState();
}

class _AskAtomAiDialogState extends State<_AskAtomAiDialog> {
  Timer? _escapeTimer;
  bool _canGiveUp = false;

  @override
  void initState() {
    super.initState();
    // Started only once the dialog is on screen, so it can always close itself
    // no matter how quickly the request finishes.
    WidgetsBinding.instance.addPostFrameCallback((_) => _run());
    // A blocking dialog with no exit is a trap if anything hangs past the
    // request's own timeout, so an escape appears after a while.
    _escapeTimer = Timer(const Duration(seconds: 30), () {
      if (mounted) setState(() => _canGiveUp = true);
    });
  }

  @override
  void dispose() {
    _escapeTimer?.cancel();
    super.dispose();
  }

  Future<void> _run() async {
    await widget.controller.askAtomAi();
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return PopScope(
      canPop: false,
      child: AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 6),
            Container(
              width: 52,
              height: 52,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.primary.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.auto_awesome_rounded,
                color: colors.primary,
                size: 26,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Atom AI',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 8),
            Obx(
              () => Text(
                widget.controller.aiStage.value.isEmpty
                    ? 'Getting started…'
                    : widget.controller.aiStage.value,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
              ),
            ),
            const SizedBox(height: 18),
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 3),
            ),
            const SizedBox(height: 10),
            Text(
              'Please keep this open.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
            ),
            if (_canGiveUp) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Taking too long — close'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
