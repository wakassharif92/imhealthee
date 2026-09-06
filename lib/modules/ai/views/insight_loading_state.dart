import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/widgets/app_loader.dart';
import '../controllers/ai_controller.dart';

/// Narrates what an in-flight AI insight is currently doing
/// (`AIController.insightStatus`), so a slow response reads as progress
/// rather than a frozen spinner.
///
/// Shared by the Day Insights sheet and the AI Insights page so every long
/// AI call explains itself the same way.
class InsightLoadingState extends StatelessWidget {
  const InsightLoadingState({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const AppLoader(),
        const SizedBox(height: 16),
        Obx(() {
          final status = Get.find<AIController>().insightStatus.value;
          if (status.isEmpty) {
            return const SizedBox.shrink();
          }
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              status,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
            ),
          );
        }),
      ],
    );
  }
}
