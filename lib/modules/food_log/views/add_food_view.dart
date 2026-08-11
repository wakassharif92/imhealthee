import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/widgets/app_gradient_background.dart';
import '../controllers/food_controller.dart';

class AddFoodView extends GetView<FoodController> {
  const AddFoodView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.transparent,
      body: AppGradientBackground(
        child: SafeArea(
          child: AddFoodForm(
            title: 'Add food',
            isSheet: false,
          ),
        ),
      ),
    );
  }
}

class AddFoodSheet extends StatelessWidget {
  const AddFoodSheet({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return DraggableScrollableSheet(
      initialChildSize: 0.88,
      minChildSize: 0.72,
      maxChildSize: 0.96,
      expand: false,
      builder: (context, scrollController) {
        return DecoratedBox(
          decoration: BoxDecoration(
            gradient: AppGradientBackground.gradient,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border.all(color: colors.outlineVariant),
            boxShadow: [
              BoxShadow(
                color: colors.shadow.withValues(alpha: 0.12),
                blurRadius: 20,
                offset: const Offset(0, -10),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: AddFoodForm(
              title: 'What did you eat?',
              isSheet: true,
              scrollController: scrollController,
            ),
          ),
        );
      },
    );
  }
}

class AddFoodForm extends GetView<FoodController> {
  const AddFoodForm({
    Key? key,
    required this.title,
    required this.isSheet,
    this.scrollController,
  }) : super(key: key);

  final String title;
  final bool isSheet;
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final colors = Theme.of(context).colorScheme;

    return Obx(
      () {
        final isBusy = controller.isScanningImage.value;

        return Stack(
          children: [
            AbsorbPointer(
              absorbing: isBusy,
              child: ListView(
                controller: scrollController,
                padding: EdgeInsets.fromLTRB(16, 12, 16, bottomInset + 24),
                children: [
                  if (isSheet) ...[
                    Center(
                      child: Container(
                        width: 42,
                        height: 5,
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.outlineVariant,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style:
                              Theme.of(context).textTheme.headlineSmall?.copyWith(
                                    fontSize: 34,
                                    height: 1.15,
                                    fontWeight: FontWeight.w400,
                                    color: colors.onSurface,
                                  ),
                        ),
                      ),
                      if (isSheet)
                        DecoratedBox(
                          decoration: const BoxDecoration(
                            color: Color(0xFF3D5308),
                            shape: BoxShape.circle,
                          ),
                          child: SizedBox(
                            width: 30,
                            height: 30,
                            child: IconButton(
                              padding: EdgeInsets.zero,
                              tooltip: 'Close',
                              onPressed:
                                  isBusy ? null : () => Get.back<void>(),
                              icon: const Icon(
                                Icons.close,
                                color: Colors.white,
                                size: 18,
                                weight: 20.0,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Stack(
                    children: [
                      TextField(
                        controller: controller.textController,
                        maxLines: 6,
                        decoration: InputDecoration(
                          hintText: 'What you have eaten',
                          alignLabelWithHint: true,
                          filled: true,
                          fillColor: colors.surfaceContainerHighest,
                          contentPadding:
                              const EdgeInsets.fromLTRB(16, 16, 64, 52),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      Obx(() {
                        final selectedTime = controller.manualLoggedAt.value;
                        if (selectedTime == null ||
                            !controller.useManualTime.value) {
                          return const SizedBox.shrink();
                        }

                        return Positioned(
                          left: 14,
                          bottom: 12,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: colors.primaryContainer,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${selectedTime.day}/${selectedTime.month}/${selectedTime.year} · ${TimeOfDay.fromDateTime(selectedTime).format(context)}',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelMedium
                                  ?.copyWith(
                                    color: colors.onPrimaryContainer,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          ),
                        );
                      }),
                      Positioned(
                        right: 10,
                        bottom: 10,
                        child: DecoratedBox(
                          decoration: const BoxDecoration(
                            color: Color(0xFF3D5308),
                            shape: BoxShape.circle,
                          ),
                          child: SizedBox(
                            width: 35,
                            height: 35,
                            child: IconButton(
                              padding: EdgeInsets.zero,
                              tooltip: 'Take image',
                              onPressed: controller.onTapCamera,
                              icon: const Icon(
                                Icons.camera_alt_outlined,
                                color: Colors.white,
                                size: 18,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  Obx(() {
                    final imagePath = controller.selectedImageLocalPath.value;
                    if (imagePath == null || imagePath.isEmpty) {
                      return const SizedBox(height: 12);
                    }

                    return Padding(
                      padding: const EdgeInsets.only(top: 14),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(22),
                        child: Stack(
                          children: [
                            Image.file(
                              File(imagePath),
                              height: 160,
                              width: double.infinity,
                              fit: BoxFit.cover,
                            ),
                            Positioned(
                              top: 10,
                              right: 10,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.48),
                                  shape: BoxShape.circle,
                                ),
                                child: SizedBox(
                                  width: 32,
                                  height: 32,
                                  child: IconButton(
                                    padding: EdgeInsets.zero,
                                    tooltip: 'Remove image',
                                    onPressed: controller.clearSelectedImage,
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      color: Colors.white,
                                      size: 18,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 12),
                  Obx(
                    () => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: [
                            ChoiceChip(
                              label: const Text('Auto time'),
                              selected: !controller.useManualTime.value,
                              onSelected: (_) => controller.setUseManualTime(false),
                              shape: const StadiumBorder(),
                              showCheckmark: true,
                              checkmarkColor: Colors.white,
                              backgroundColor: const Color(0xFF3D5308),
                              selectedColor: const Color(0xFF3D5308),
                              side: BorderSide.none,
                              labelStyle: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            ChoiceChip(
                              label: const Text('Set Date & Time'),
                              selected: controller.useManualTime.value,
                              onSelected: (_) async {
                                controller.setUseManualTime(true);
                                await controller.pickManualLoggedDateTime(context);
                                if (controller.manualLoggedAt.value == null) {
                                  controller.setUseManualTime(false);
                                }
                              },
                              shape: const StadiumBorder(),
                              showCheckmark: true,
                              checkmarkColor: Colors.white,
                              backgroundColor: const Color(0xFF3D5308),
                              selectedColor: const Color(0xFF3D5308),
                              side: BorderSide.none,
                              labelStyle: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Obx(
                    () => SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF3D5308),
                          foregroundColor: Colors.white,
                          shape: const StadiumBorder(),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 16,
                          ),
                        ),
                        onPressed:
                            controller.isLoading.value ? null : controller.addFood,
                        child: SizedBox(
                          height: 22,
                          child: Center(
                            child: controller.isLoading.value
                                ? SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.2,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        Theme.of(context).colorScheme.onPrimary,
                                      ),
                                    ),
                                  )
                                : const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.save_outlined, size: 18),
                                      SizedBox(width: 8),
                                      Text(
                                        'Save',
                                        style: TextStyle(fontSize: 15.0),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (isBusy)
              Positioned.fill(
                child: ColoredBox(
                  color: colors.scrim.withValues(alpha: 0.18),
                  child: Center(
                    child: Container(
                      width: 84,
                      height: 84,
                      decoration: BoxDecoration(
                        color: colors.surface.withValues(alpha: 0.96),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: colors.shadow.withValues(alpha: 0.12),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Center(
                        child: CircularProgressIndicator(
                          strokeWidth: 3,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(colors.primary),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
