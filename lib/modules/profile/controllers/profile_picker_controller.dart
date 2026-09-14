import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/services/analytics_service.dart';

import '../../../core/services/developer_gallery_service.dart';
import '../../../core/services/session_service.dart';
import '../../../core/services/subscription_service.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/country_picker_field.dart';
import '../../../data/models/account_profile_model.dart';
import '../../../data/models/user_model.dart';
import '../../../data/providers/social_provider.dart';
import '../../../data/repositories/user_repository.dart';
import '../../../routes/app_routes.dart';

class ProfilePickerController extends GetxController {
  final _session = Get.find<SessionService>();
  final _repository = Get.find<UserRepository>();
  final _socialProvider = Get.find<SocialProvider>();
  final _subscriptionService = Get.find<SubscriptionService>();
  final _developerGallery = Get.find<DeveloperGalleryService>();

  final Rxn<UserModel> user = Rxn<UserModel>();
  final isLoading = false.obs;
  final isLoggingOut = false.obs;
  final isUpdatingProfileDetails = false.obs;
  final addNameController = TextEditingController();
  final relationshipController = TextEditingController(text: 'Child');
  final profileNameController = TextEditingController();
  final countryController = TextEditingController();
  final selectedGender = ''.obs;
  final selectedHeightUnit = 'cm'.obs;
  final selectedHeightValue = 170.0.obs;
  final selectedWeightValue = 65.0.obs;
  final selectedDateOfBirth = Rxn<DateTime>();
  final pendingProfileId = RxnString();

  @override
  void onInit() {
    super.onInit();
    loadProfiles();
  }

  List<AccountProfileModel> get profiles => user.value?.profiles ?? const [];

  Future<void> loadProfiles() async {
    if (_developerGallery.isPreviewing.value) return;
    if (_session.userId.value.isEmpty) return;
    isLoading.value = true;
    user.value = await _repository.getCurrentUser(_session.userId.value);
    isLoading.value = false;
  }

  Future<void> selectProfile(AccountProfileModel profile) async {
    if (!profile.hasCompletedDetails) {
      _seedProfileDetails(profile);
      pendingProfileId.value = profile.id;
      Get.to<void>(
        () => const _RequiredProfileDetailsView(),
        fullscreenDialog: true,
        preventDuplicates: false,
      );
      return;
    }

    await _session.selectProfile(
      profileId: profile.id,
      profileName: profile.name,
    );
    Get.offAllNamed(AppRoutes.home);
  }

  Future<void> confirmLogout() async {
    if (isLoggingOut.value) {
      return;
    }

    await Get.dialog<void>(
      AlertDialog(
        title: const Text('Log out?'),
        content: const Text('Do you want to log out of your account?'),
        actions: [
          Obx(
            () => TextButton(
              onPressed: isLoggingOut.value ? null : () => Get.back<void>(),
              child: const SizedBox(
                width: 52,
                child: Center(child: Text('Cancel')),
              ),
            ),
          ),
          Obx(
            () => FilledButton(
              onPressed: isLoggingOut.value
                  ? null
                  : () async {
                      isLoggingOut.value = true;
                      try {
                        await _session.logout();
                        Get.offAllNamed(AppRoutes.login);
                      } finally {
                        isLoggingOut.value = false;
                      }
                    },
              child: SizedBox(
                width: 58,
                height: 22,
                child: Center(
                  child: isLoggingOut.value
                      ? const ButtonLoadingIndicator()
                      : const Text('Log out'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _seedProfileDetails(AccountProfileModel profile) {
    profileNameController.text = profile.name;
    countryController.text = profile.country ?? '';
    selectedGender.value = profile.gender ?? '';
    selectedDateOfBirth.value = profile.dateOfBirth;
    selectedWeightValue.value = profile.weightKg?.clamp(20, 200) ?? 65;

    final unit = profile.heightDisplayUnit == 'ft' ? 'ft' : 'cm';
    selectedHeightUnit.value = unit;

    if (profile.heightCm != null) {
      selectedHeightValue.value = unit == 'ft'
          ? _cmToFeet(profile.heightCm!)
          : profile.heightCm!.clamp(120, 220);
    } else {
      selectedHeightValue.value = unit == 'ft' ? 5.6 : 170;
    }
  }

  void updateHeightUnit(String unit) {
    if (selectedHeightUnit.value == unit) {
      return;
    }

    if (unit == 'ft') {
      selectedHeightValue.value = _cmToFeet(selectedHeightValue.value);
    } else {
      selectedHeightValue.value = _feetToCm(selectedHeightValue.value);
    }
    selectedHeightUnit.value = unit;
  }

  String heightLabel() {
    if (selectedHeightUnit.value == 'cm') {
      return '${selectedHeightValue.value.round()} cm';
    }

    final totalInches = (selectedHeightValue.value * 12).round();
    final feet = totalInches ~/ 12;
    final inches = totalInches % 12;
    return '$feet\'$inches"';
  }

  String weightLabel() => '${selectedWeightValue.value.round()} kg';

  Future<void> pickDateOfBirth() async {
    final now = DateTime.now();
    final initialDate = selectedDateOfBirth.value ??
        DateTime(now.year - 20, now.month, now.day);
    final picked = await showDatePicker(
      context: Get.context!,
      initialDate: initialDate,
      firstDate: DateTime(1930),
      lastDate: DateTime(now.year - 3, now.month, now.day),
    );
    if (picked != null) {
      selectedDateOfBirth.value = picked;
    }
  }

  String dateLabel(DateTime value) {
    return '${value.day}/${value.month}/${value.year}';
  }

  double _feetToCm(double feet) => feet * 30.48;

  double _cmToFeet(double cm) => cm / 30.48;

  Future<void> saveProfileDetails() async {
    final profileId = pendingProfileId.value;
    if (profileId == null || profileId.isEmpty) {
      Get.snackbar('Profile', 'Unable to find the selected profile.');
      return;
    }

    final trimmedName = profileNameController.text.trim();
    final trimmedCountry = countryController.text.trim();
    final dob = selectedDateOfBirth.value;

    if (trimmedName.isEmpty) {
      Get.snackbar('Profile', 'Enter the profile name.');
      return;
    }
    if (dob == null) {
      Get.snackbar('Profile', 'Select the date of birth.');
      return;
    }
    if (trimmedCountry.isEmpty) {
      Get.snackbar('Profile', 'Enter the country.');
      return;
    }
    if (selectedGender.value.isEmpty) {
      Get.snackbar('Profile', 'Select the gender.');
      return;
    }

    final heightCm = selectedHeightUnit.value == 'ft'
        ? _feetToCm(selectedHeightValue.value)
        : selectedHeightValue.value;
    final weightKg = selectedWeightValue.value;

    isUpdatingProfileDetails.value = true;
    try {
      final updatedUser = await _repository.updateProfileDetails(
        userId: _session.userId.value,
        profileId: profileId,
        name: trimmedName,
        heightCm: double.parse(heightCm.toStringAsFixed(1)),
        weightKg: double.parse(weightKg.toStringAsFixed(1)),
        heightDisplayUnit: selectedHeightUnit.value,
        dateOfBirth: dob,
        country: trimmedCountry,
        gender: selectedGender.value,
      );
      user.value = updatedUser;

      try {
        await _socialProvider.upsertAppUser(updatedUser);
      } catch (_) {
        // Directory sync should not block onboarding.
      }

      final completedProfile = updatedUser.profiles.firstWhere(
        (profile) => profile.id == profileId,
      );

      await _session.selectProfile(
        profileId: completedProfile.id,
        profileName: completedProfile.name,
      );

      pendingProfileId.value = null;
      if (Get.currentRoute != AppRoutes.selectProfile) {
        Get.back<void>();
      }
      Get.offAllNamed(AppRoutes.home);
    } finally {
      isUpdatingProfileDetails.value = false;
    }
  }

  Future<void> addProfile() async {
    final name = addNameController.text.trim();
    final relationship = relationshipController.text.trim();
    if (name.isEmpty) {
      Get.snackbar('Add profile', 'Enter a profile name.');
      return;
    }
    final currentProfiles = user.value?.profiles.length ?? 0;
    final canAdd = await _subscriptionService.canAddProfile(currentProfiles);
    if (!canAdd) {
      return;
    }
    isLoading.value = true;
    try {
      final updatedUser = await _repository.addProfile(
        userId: _session.userId.value,
        name: name,
        relationship: relationship,
      );
      user.value = updatedUser;
      try {
        await _socialProvider.upsertAppUser(updatedUser);
      } catch (_) {
        // Directory sync should not block profile creation.
      }

      Get.find<AnalyticsService>()
          .profileCreated(updatedUser.profiles.length);
      final newProfile = updatedUser.profiles.last;
      addNameController.clear();
      relationshipController.text = 'Child';
      Get.back<void>();

      _seedProfileDetails(newProfile);
      pendingProfileId.value = newProfile.id;
      Get.to<void>(
        () => const _RequiredProfileDetailsView(),
        fullscreenDialog: true,
        preventDuplicates: false,
      );
    } finally {
      isLoading.value = false;
    }
  }

  void openAddProfileSheet() {
    Get.bottomSheet<void>(
      SafeArea(
        child: Material(
          color: Get.theme.scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: addNameController,
                  decoration: const InputDecoration(
                    labelText: 'Profile name',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: relationshipController,
                  decoration: const InputDecoration(
                    labelText: 'Relationship',
                    hintText: 'Child, Kid, Parent...',
                    prefixIcon: Icon(Icons.family_restroom_outlined),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: addProfile,
                  icon: const Icon(Icons.add),
                  label: const Text('Add profile'),
                ),
              ],
            ),
          ),
        ),
      ),
      isScrollControlled: true,
    );
  }

  @override
  void onClose() {
    addNameController.dispose();
    relationshipController.dispose();
    profileNameController.dispose();
    countryController.dispose();
    super.onClose();
  }
}

class _SelectionPill extends StatelessWidget {
  const _SelectionPill({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Material(
      color: isSelected ? const Color(0xFF3D5308) : colors.surface,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color:
                  isSelected ? const Color(0xFF3D5308) : colors.outlineVariant,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: isSelected ? Colors.white : colors.onSurface,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ),
      ),
    );
  }
}

class _RequiredProfileDetailsView extends GetView<ProfilePickerController> {
  const _RequiredProfileDetailsView();

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: Get.theme.scaffoldBackgroundColor,
        resizeToAvoidBottomInset: true,
        body: SafeArea(
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
            children: [
              Text(
                'Tell us about this profile',
                style: Get.textTheme.headlineLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'We need the profile name, height, weight, date of birth, country, and gender before continuing.',
                style: Get.textTheme.bodyLarge?.copyWith(height: 1.4),
              ),
              const SizedBox(height: 22),
              TextField(
                controller: controller.profileNameController,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Profile name',
                  prefixIcon: Icon(Icons.person_outline_rounded),
                ),
              ),
              const SizedBox(height: 16),
              Obx(
                () => Row(
                  children: [
                    Expanded(
                      child: _SelectionPill(
                        label: 'cm',
                        isSelected: controller.selectedHeightUnit.value == 'cm',
                        onTap: () => controller.updateHeightUnit('cm'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _SelectionPill(
                        label: 'feet',
                        isSelected: controller.selectedHeightUnit.value == 'ft',
                        onTap: () => controller.updateHeightUnit('ft'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Obx(
                () => Text(
                  'Height: ${controller.heightLabel()}',
                  style: Get.textTheme.titleMedium,
                ),
              ),
              Obx(
                () => Slider(
                  value: controller.selectedHeightValue.value,
                  min: controller.selectedHeightUnit.value == 'cm' ? 120 : 4.0,
                  max: controller.selectedHeightUnit.value == 'cm' ? 220 : 7.2,
                  divisions:
                      controller.selectedHeightUnit.value == 'cm' ? 100 : 38,
                  onChanged: (value) =>
                      controller.selectedHeightValue.value = value,
                ),
              ),
              const SizedBox(height: 14),
              Obx(
                () => Text(
                  'Weight: ${controller.weightLabel()}',
                  style: Get.textTheme.titleMedium,
                ),
              ),
              Obx(
                () => Slider(
                  value: controller.selectedWeightValue.value,
                  min: 20,
                  max: 200,
                  divisions: 180,
                  onChanged: (value) =>
                      controller.selectedWeightValue.value = value,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Date of birth',
                style: Get.textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Obx(
                () => InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: controller.pickDateOfBirth,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 16,
                    ),
                    decoration: BoxDecoration(
                      color: Get.theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: Get.theme.colorScheme.outlineVariant,
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.cake_outlined),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            controller.selectedDateOfBirth.value == null
                                ? 'Select date of birth'
                                : controller.dateLabel(
                                    controller.selectedDateOfBirth.value!,
                                  ),
                            style: Get.textTheme.bodyLarge,
                          ),
                        ),
                        const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              CountryPickerField(controller: controller.countryController),
              const SizedBox(height: 16),
              Text(
                'Gender',
                style: Get.textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              Obx(
                () => Row(
                  children: [
                    Expanded(
                      child: _SelectionPill(
                        label: 'Male',
                        isSelected: controller.selectedGender.value == 'Male',
                        onTap: () => controller.selectedGender.value = 'Male',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _SelectionPill(
                        label: 'Female',
                        isSelected: controller.selectedGender.value == 'Female',
                        onTap: () => controller.selectedGender.value = 'Female',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _SelectionPill(
                        label: 'Trans',
                        isSelected: controller.selectedGender.value == 'Trans',
                        onTap: () => controller.selectedGender.value = 'Trans',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Obx(
                () => SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: controller.isUpdatingProfileDetails.value
                        ? null
                        : controller.saveProfileDetails,
                    child: controller.isUpdatingProfileDetails.value
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Continue'),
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
