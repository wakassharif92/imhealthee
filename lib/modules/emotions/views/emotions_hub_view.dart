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
                        : controller.askAtomAi,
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

class _EmotionHistoryCard extends StatelessWidget {
  const _EmotionHistoryCard({required this.item});

  final EmotionCheckInModel item;

  @override
  Widget build(BuildContext context) {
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
              Text(
                _dateLabel(item.createdAt),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ],
          ),
          if (item.reason.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(item.reason),
          ],
          const SizedBox(height: 8),
          Text(
            item.aiAdvice,
            style: Theme.of(context).textTheme.bodySmall,
          ),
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
