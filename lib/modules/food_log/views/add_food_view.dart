import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_gradient_background.dart';
import '../../../data/models/food_entry_model.dart';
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

class AddLogTypeSheet extends StatelessWidget {
  const AddLogTypeSheet({
    Key? key,
    required this.onFoodTap,
    required this.onDrinkTap,
  }) : super(key: key);

  final VoidCallback onFoodTap;
  final VoidCallback onDrinkTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final bottomSafePadding = MediaQuery.of(context).padding.bottom;

    return _ThemedLogSheetFrame(
      initialChildSize: 0.44,
      minChildSize: 0.36,
      maxChildSize: 0.56,
      child: Padding(
        padding: EdgeInsets.fromLTRB(18, 12, 18, 24 + bottomSafePadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SheetHandle(),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'What are you adding?',
                    style: textTheme.headlineSmall?.copyWith(
                      fontSize: 30,
                      height: 1.1,
                      fontWeight: FontWeight.w500,
                      color: colors.onSurface,
                    ),
                  ),
                ),
                _SheetCloseButton(onPressed: () => Get.back<void>()),
              ],
            ),
            const SizedBox(height: 22),
            Expanded(
              child: Row(
                children: [
                  Expanded(
                    child: _LogTypeCard(
                      title: 'Food',
                      subtitle: 'Meal, snack, image',
                      icon: Icons.restaurant_rounded,
                      onTap: onFoodTap,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _LogTypeCard(
                      title: 'Drink',
                      subtitle: 'Water, tea, coffee',
                      icon: Icons.local_drink_rounded,
                      onTap: onDrinkTap,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AddDrinkSheet extends StatefulWidget {
  const AddDrinkSheet({Key? key, this.editingEntry}) : super(key: key);

  final FoodEntryModel? editingEntry;

  @override
  State<AddDrinkSheet> createState() => _AddDrinkSheetState();
}

class _AddDrinkSheetState extends State<AddDrinkSheet> {
  static const _drinks = [
    _DrinkOption('Water', Icons.water_drop_rounded, ['hydration']),
    _DrinkOption('Spark', Icons.bolt_rounded, ['carbonated', 'sugar']),
    _DrinkOption('Coffee', Icons.coffee_rounded, ['caffeine']),
    _DrinkOption('Tea', Icons.emoji_food_beverage_rounded, ['caffeine']),
    _DrinkOption('Tea with milk', Icons.local_cafe_rounded, [
      'caffeine',
      'dairy',
    ]),
    _DrinkOption('Milk', Icons.opacity_rounded, ['dairy']),
    _DrinkOption('Juice', Icons.local_bar_rounded, ['sugar']),
    _DrinkOption('Soft drink', Icons.bubble_chart_rounded, [
      'carbonated',
      'sugar',
    ]),
    _DrinkOption('Alcohol', Icons.wine_bar_rounded, ['alcohol']),
    _DrinkOption('Beer', Icons.sports_bar_rounded, ['alcohol']),
    _DrinkOption('Mint margarita', Icons.local_drink_rounded, [
      'sugar',
      'hydration',
    ]),
    _DrinkOption('Other', Icons.edit_rounded, ['custom']),
  ];

  _DrinkOption? _selectedDrink;
  double _amountMl = 250;
  final _customDrinkController = TextEditingController();
  final _noteController = TextEditingController();

  bool get _isEditing => widget.editingEntry != null;

  @override
  void initState() {
    super.initState();
    final entry = widget.editingEntry;
    if (entry == null) {
      return;
    }

    final matchedPreset = _drinks.firstWhere(
      (option) =>
          !option.isCustom &&
          option.name.toLowerCase() == (entry.drinkName ?? '').toLowerCase(),
      orElse: () => _DrinkOption(
        entry.drinkName ?? 'Drink',
        Icons.local_drink_rounded,
        entry.drinkTags,
      ),
    );
    _selectedDrink = matchedPreset;
    _amountMl = (entry.drinkAmountMl ?? 250).toDouble().clamp(50, 2500);
    _noteController.text = entry.drinkNote ?? '';

    final controller = Get.find<FoodController>();
    controller.startEditDrink(entry);
  }

  String get _amountLabel {
    final amount = _amountMl.round();
    if (amount >= 1000) {
      return '${(amount / 1000).toStringAsFixed(amount % 1000 == 0 ? 0 : 1)} L';
    }
    return '$amount ml';
  }

  String get _servingHint {
    final amount = _amountMl.round();
    if (amount < 90) {
      return 'Small sip';
    }
    if (amount < 180) {
      return 'Small tea cup';
    }
    if (amount < 320) {
      return 'About 1 regular glass or cup';
    }
    if (amount < 550) {
      return 'Large glass or cafe cup';
    }
    if (amount < 850) {
      return 'Medium bottle';
    }
    if (amount < 1050) {
      return 'Large bottle';
    }
    if (amount < 1320) {
      return 'About 1 Stanley cup';
    }
    if (amount < 1800) {
      return 'Large tumbler refill';
    }
    return 'Family bottle or multiple refills';
  }

  String _drinkNameForSave(_DrinkOption selectedDrink) {
    if (!selectedDrink.isCustom) {
      return selectedDrink.name;
    }
    return _customDrinkController.text.trim();
  }

  @override
  void dispose() {
    _customDrinkController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final controller = Get.find<FoodController>();
    final selectedDrink = _selectedDrink;

    return _ThemedLogSheetFrame(
      initialChildSize: selectedDrink == null ? 0.78 : 0.9,
      minChildSize: 0.56,
      maxChildSize: 0.96,
      child: Obx(
        () => AbsorbPointer(
          absorbing: controller.isLoading.value,
          child: SafeArea(
            top: false,
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                18,
                12,
                18,
                24 + MediaQuery.of(context).viewInsets.bottom,
              ),
              children: [
                const _SheetHandle(),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _isEditing
                            ? 'Edit ${selectedDrink?.name ?? 'drink'}'
                            : selectedDrink?.name ?? 'Choose drink',
                        style: textTheme.headlineSmall?.copyWith(
                          fontSize: 32,
                          height: 1.08,
                          fontWeight: FontWeight.w500,
                          color: colors.onSurface,
                        ),
                      ),
                    ),
                    _SheetCloseButton(
                      onPressed: () {
                        controller.cancelEdit();
                        Get.back<void>();
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final drink in _drinks)
                      _DrinkChoiceChip(
                        option: drink,
                        selected: selectedDrink?.name == drink.name,
                        onTap: () => setState(() => _selectedDrink = drink),
                      ),
                  ],
                ),
                if (selectedDrink != null) ...[
                  if (selectedDrink.isCustom) ...[
                    const SizedBox(height: 16),
                    TextField(
                      controller: _customDrinkController,
                      textInputAction: TextInputAction.done,
                      decoration: InputDecoration(
                        hintText:
                            'Drink name or recipe, e.g. lemonade with mint',
                        prefixIcon: const Icon(Icons.edit_rounded),
                        filled: true,
                        fillColor: colors.surfaceContainerHighest,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(22),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 28),
                  Center(
                    child: _DrinkGlass(
                      amountRatio: (_amountMl - 50) / (2500 - 50),
                      amountLabel: _amountLabel,
                    ),
                  ),
                  const SizedBox(height: 22),
                  Column(
                    children: [
                      Text(
                        _amountLabel,
                        textAlign: TextAlign.center,
                        style: textTheme.headlineSmall?.copyWith(
                          fontSize: 24,
                          fontWeight: FontWeight.w600,
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _servingHint,
                        textAlign: TextAlign.center,
                        style: textTheme.titleMedium?.copyWith(
                          color: colors.onSurface.withValues(alpha: 0.76),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 7,
                      activeTrackColor: colors.primary,
                      inactiveTrackColor:
                          colors.outlineVariant.withValues(alpha: 0.82),
                      thumbColor: colors.primary,
                      overlayColor: colors.primary.withValues(alpha: 0.12),
                    ),
                    child: Slider(
                      min: 50,
                      max: 2500,
                      divisions: 49,
                      value: _amountMl,
                      label: _amountLabel,
                      onChanged: (value) => setState(() => _amountMl = value),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '50 ml',
                          style: textTheme.labelMedium?.copyWith(
                            color: colors.onSurface.withValues(alpha: 0.7),
                          ),
                        ),
                        Text(
                          '2.5 L',
                          style: textTheme.labelMedium?.copyWith(
                            color: colors.onSurface.withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Obx(
                    () {
                      final selectedTime = controller.manualLoggedAt.value;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              ChoiceChip(
                                label: const Text('Auto time'),
                                selected: !controller.useManualTime.value,
                                onSelected: (_) =>
                                    controller.setUseManualTime(false),
                                shape: const StadiumBorder(),
                                showCheckmark: false,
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
                                  await controller.pickManualLoggedDateTime(
                                    context,
                                  );
                                  if (controller.manualLoggedAt.value == null) {
                                    controller.setUseManualTime(false);
                                  }
                                },
                                shape: const StadiumBorder(),
                                showCheckmark: false,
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
                          if (controller.useManualTime.value &&
                              selectedTime != null) ...[
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: colors.primaryContainer,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '${selectedTime.day}/${selectedTime.month}/${selectedTime.year} · ${TimeOfDay.fromDateTime(selectedTime).format(context)}',
                                style: textTheme.labelMedium?.copyWith(
                                  color: colors.onPrimaryContainer,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _noteController,
                    maxLines: 2,
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(
                      hintText:
                          'Note for AI, e.g. "no sugar" or "black coffee" (optional)',
                      prefixIcon: const Icon(Icons.sticky_note_2_outlined),
                      filled: true,
                      fillColor: colors.surfaceContainerHighest,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(22),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Obx(
                    () => SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF3D5308),
                          foregroundColor: Colors.white,
                          shape: const StadiumBorder(),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 16,
                          ),
                        ),
                        onPressed: controller.isLoading.value
                            ? null
                            : () {
                                final note = _noteController.text.trim();
                                controller.addDrink(
                                  drinkName: _drinkNameForSave(selectedDrink),
                                  amountMl: _amountMl.round(),
                                  tags: selectedDrink.tags,
                                  note: note.isEmpty ? null : note,
                                );
                              },
                        icon: controller.isLoading.value
                            ? const ButtonLoadingIndicator(color: Colors.white)
                            : const Icon(Icons.save_outlined, size: 18),
                        label: Text(_isEditing ? 'Update drink' : 'Save drink'),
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
}

class _ThemedLogSheetFrame extends StatelessWidget {
  const _ThemedLogSheetFrame({
    required this.child,
    required this.initialChildSize,
    required this.minChildSize,
    required this.maxChildSize,
  });

  final Widget child;
  final double initialChildSize;
  final double minChildSize;
  final double maxChildSize;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return DraggableScrollableSheet(
      initialChildSize: initialChildSize,
      minChildSize: minChildSize,
      maxChildSize: maxChildSize,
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
          child: PrimaryScrollController(
            controller: scrollController,
            child: child,
          ),
        );
      },
    );
  }
}

class _SheetHandle extends StatelessWidget {
  const _SheetHandle();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 42,
        height: 5,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.outlineVariant,
          borderRadius: BorderRadius.circular(99),
        ),
      ),
    );
  }
}

class _SheetCloseButton extends StatelessWidget {
  const _SheetCloseButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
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
          onPressed: onPressed,
          icon: const Icon(
            Icons.close,
            color: Colors.white,
            size: 18,
            weight: 20.0,
          ),
        ),
      ),
    );
  }
}

class _LogTypeCard extends StatelessWidget {
  const _LogTypeCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: colors.surfaceContainerHighest.withValues(alpha: 0.9),
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.primary,
                  shape: BoxShape.circle,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Icon(icon, color: colors.onPrimary, size: 24),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: textTheme.titleLarge?.copyWith(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colors.onSurface.withValues(alpha: 0.72),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DrinkChoiceChip extends StatelessWidget {
  const _DrinkChoiceChip({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final _DrinkOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return ChoiceChip(
      avatar: Icon(
        option.icon,
        size: 18,
        color: selected ? colors.onPrimary : colors.onSurface,
      ),
      label: Text(option.name),
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      backgroundColor: colors.surfaceContainerHighest,
      selectedColor: colors.primary,
      side: BorderSide(
        color: selected ? colors.primary : colors.outlineVariant,
      ),
      shape: const StadiumBorder(),
      labelStyle: TextStyle(
        color: selected ? colors.onPrimary : colors.onSurface,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _DrinkGlass extends StatelessWidget {
  const _DrinkGlass({
    required this.amountRatio,
    required this.amountLabel,
  });

  final double amountRatio;
  final String amountLabel;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final fillRatio = amountRatio.clamp(0.0, 1.0);
    final glassHeight = 130 + (fillRatio * 90);
    final glassWidth = 112 + (fillRatio * 36);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      width: glassWidth,
      height: glassHeight,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.28),
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(22),
          bottom: Radius.circular(36),
        ),
        border: Border.all(
          color: colors.onSurface.withValues(alpha: 0.52),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: colors.shadow.withValues(alpha: 0.12),
            blurRadius: 22,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          AnimatedFractionallySizedBox(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            heightFactor: 0.18 + (fillRatio * 0.72),
            widthFactor: 1,
            alignment: Alignment.bottomCenter,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colors.primary.withValues(alpha: 0.76),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(16),
                  bottom: Radius.circular(28),
                ),
              ),
            ),
          ),
          Center(
            child: Text(
              amountLabel,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w800,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DrinkOption {
  const _DrinkOption(this.name, this.icon, this.tags);

  final String name;
  final IconData icon;
  final List<String> tags;

  bool get isCustom => name == 'Other';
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
        final isEditing = controller.editingEntryId.value != null;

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
                          isEditing ? 'Edit food' : title,
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(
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
                              onPressed: isBusy
                                  ? null
                                  : () {
                                      controller.cancelEdit();
                                      Get.back<void>();
                                    },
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
                              onSelected: (_) =>
                                  controller.setUseManualTime(false),
                              shape: const StadiumBorder(),
                              showCheckmark: false,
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
                                await controller
                                    .pickManualLoggedDateTime(context);
                                if (controller.manualLoggedAt.value == null) {
                                  controller.setUseManualTime(false);
                                }
                              },
                              shape: const StadiumBorder(),
                              showCheckmark: false,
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
                        onPressed: controller.isLoading.value
                            ? null
                            : controller.addFood,
                        child: SizedBox(
                          height: 22,
                          child: Center(
                            child: controller.isLoading.value
                                ? const ButtonLoadingIndicator()
                                : Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.save_outlined, size: 18),
                                      const SizedBox(width: 8),
                                      Text(
                                        isEditing ? 'Update' : 'Save',
                                        style: const TextStyle(fontSize: 15.0),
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
