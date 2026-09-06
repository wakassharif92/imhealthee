import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/app_config.dart';
import '../../../core/services/developer_gallery_service.dart';
import '../../../core/services/session_service.dart';
import '../../../core/services/theme_service.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/country_picker_field.dart';
import '../../../data/providers/social_provider.dart';
import '../../../data/models/account_profile_model.dart';
import '../../../data/models/food_entry_model.dart';
import '../../../data/models/health_hub_models.dart';
import '../../../data/models/meal_plan_model.dart';
import '../../../data/models/nutrition_targets_model.dart';
import '../../../data/models/nutrition_totals_model.dart';
import '../../../data/models/routine_plan_model.dart';
import '../../../data/models/step_entry_model.dart';
import '../../../data/repositories/food_repository.dart';
import '../../../data/repositories/health_hub_repository.dart';
import '../../../data/repositories/meal_plan_repository.dart';
import '../../../data/repositories/routine_plan_repository.dart';
import '../../../data/repositories/step_repository.dart';
import '../../../data/models/user_model.dart';
import '../../../data/repositories/user_repository.dart';
import '../../../routes/app_routes.dart';
import '../views/subscription_view.dart';
import 'subscription_controller.dart';

enum ReportSection {
  food,
  steps,
  medicines,
  vitals,
  appointments,
  records,
  mealPlan,
  routinePlan,
}

extension ReportSectionLabel on ReportSection {
  String get label {
    switch (this) {
      case ReportSection.food:
        return 'Meals & drinks';
      case ReportSection.steps:
        return 'Steps';
      case ReportSection.medicines:
        return 'Medicines';
      case ReportSection.vitals:
        return 'Vitals';
      case ReportSection.appointments:
        return 'Doctor visits';
      case ReportSection.records:
        return 'Reports & notes';
      case ReportSection.mealPlan:
        return 'Meal plan';
      case ReportSection.routinePlan:
        return 'Routine plan';
    }
  }

  String get description {
    switch (this) {
      case ReportSection.food:
        return 'Food/drink logs and daily calorie, protein, carb, and fat macros.';
      case ReportSection.steps:
        return 'Daily step counts.';
      case ReportSection.medicines:
        return 'Medicine list and daily intake (taken/missed) by day.';
      case ReportSection.vitals:
        return 'Vitals readings (glucose, blood pressure, etc.) by day.';
      case ReportSection.appointments:
        return 'Doctor appointments with date, reason and notes.';
      case ReportSection.records:
        return 'Saved reports, prescriptions and doctor notes.';
      case ReportSection.mealPlan:
        return 'The meal plan currently set up and its follow-through.';
      case ReportSection.routinePlan:
        return 'The routine plan currently set up and its follow-through.';
    }
  }
}

/// Raw, not-date-scoped data for one profile, fetched once right after
/// profile selection — used both to decide which sections have any data at
/// all, and (after date-filtering) as the report content itself.
class _ProfileRawData {
  const _ProfileRawData({
    required this.foodEntries,
    required this.stepEntries,
    required this.healthHub,
    required this.mealPlans,
    required this.routinePlans,
  });

  final List<FoodEntryModel> foodEntries;
  final List<StepEntryModel> stepEntries;
  final HealthHubBundle healthHub;
  final List<MealPlanModel> mealPlans;
  final List<RoutinePlanModel> routinePlans;
}

class ProfileController extends GetxController {
  final _repository = Get.find<UserRepository>();
  final _foodRepository = Get.find<FoodRepository>();
  final _stepRepository = Get.find<StepRepository>();
  final _healthHubRepository = Get.find<HealthHubRepository>();
  final _mealPlanRepository = Get.find<MealPlanRepository>();
  final _routinePlanRepository = Get.find<RoutinePlanRepository>();
  final _socialProvider = Get.find<SocialProvider>();
  final _session = Get.find<SessionService>();
  final themeService = Get.find<ThemeService>();
  final developerGalleryService = Get.find<DeveloperGalleryService>();
  final _supabase = Supabase.instance.client;

  final Rxn<UserModel> user = Rxn<UserModel>();
  final isPublic = false.obs;
  final isLoading = false.obs;
  final isExporting = false.obs;
  final isUpdatingName = false.obs;
  final isUpdatingDetails = false.obs;
  final isDeletingAccount = false.obs;
  final isLoggingOut = false.obs;
  final editNameController = TextEditingController();
  final detailsNameController = TextEditingController();
  final detailsCountryController = TextEditingController();
  final selectedGender = ''.obs;
  final selectedHeightUnit = 'cm'.obs;
  final selectedHeightValue = 170.0.obs;
  final selectedWeightValue = 65.0.obs;
  final selectedDateOfBirth = Rxn<DateTime>();

  String get activeProfileName =>
      _session.activeProfileName.value ?? user.value?.name ?? '';

  AccountProfileModel? get activeProfile {
    final userData = user.value;
    final profileId = _session.activeProfileId.value;
    if (userData == null || profileId == null) {
      return null;
    }
    return userData.profiles.cast<AccountProfileModel?>().firstWhere(
          (profile) => profile?.id == profileId,
          orElse: () => null,
        );
  }

  @override
  void onInit() {
    super.onInit();
    loadProfile();
  }

  Future<void> loadProfile() async {
    if (_session.userId.value.isEmpty) return;
    isLoading.value = true;
    final data = await _repository.getCurrentUser(_session.userId.value);
    user.value = data;
    isPublic.value = data.isPublic;
    isLoading.value = false;
  }

  Future<void> togglePublic(bool value) async {
    isPublic.value = value;
    user.value = await _repository.updatePublicStatus(
      userId: _session.userId.value,
      isPublic: value,
    );
    isPublic.value = user.value?.isPublic ?? value;
  }

  void toggleTheme(bool value) {
    themeService.toggleTheme(value);
  }

  Future<void> toggleDeveloperGallery(bool value) async {
    await developerGalleryService.setEnabled(value);
  }

  void switchProfile() {
    Get.toNamed(AppRoutes.selectProfile);
  }

  void manageProfiles() {
    Get.toNamed(AppRoutes.selectProfile);
  }

  void openSubscriptionPage() {
    Get.find<SubscriptionController>().loadState();
    Get.to(() => const SubscriptionView());
  }

  void openPersonalDetailsPage() {
    final currentProfile = activeProfile;
    if (currentProfile == null) {
      return;
    }

    detailsNameController.text = currentProfile.name;
    detailsCountryController.text = currentProfile.country ?? '';
    selectedGender.value = currentProfile.gender ?? '';
    selectedDateOfBirth.value = currentProfile.dateOfBirth;
    selectedWeightValue.value = currentProfile.weightKg?.clamp(20, 200) ?? 65;
    selectedHeightUnit.value =
        currentProfile.heightDisplayUnit == 'ft' ? 'ft' : 'cm';

    if (currentProfile.heightCm != null) {
      selectedHeightValue.value = selectedHeightUnit.value == 'ft'
          ? _cmToFeet(currentProfile.heightCm!)
          : currentProfile.heightCm!.clamp(120, 220);
    } else {
      selectedHeightValue.value = selectedHeightUnit.value == 'ft' ? 5.6 : 170;
    }

    Get.to(() => const _ProfilePersonalDetailsView());
  }

  Future<void> openEditNameSheet() async {
    final currentUser = user.value;
    if (currentUser == null) {
      return;
    }

    editNameController.text = currentUser.name;
    await Get.bottomSheet<void>(
      SafeArea(
        child: Material(
          color: Get.theme.scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            child: Obx(
              () => Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Change account name',
                    style: Get.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Choose the name you want to show across the app.',
                    style: Get.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: editNameController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Your name',
                      prefixIcon: Icon(Icons.person_outline_rounded),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: isUpdatingName.value
                          ? null
                          : () => updateAccountName(editNameController.text),
                      child: isUpdatingName.value
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Save name'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      isScrollControlled: true,
    );
  }

  Future<void> updateAccountName(String value) async {
    final trimmedName = value.trim();
    if (trimmedName.isEmpty) {
      Get.snackbar('Name', 'Enter the name you want to use.');
      return;
    }

    isUpdatingName.value = true;
    try {
      final updatedUser = await _repository.updateAccountName(
        userId: _session.userId.value,
        name: trimmedName,
      );
      user.value = updatedUser;
      await _session.updateAccountName(updatedUser.name);

      final selfProfile =
          updatedUser.profiles.cast<AccountProfileModel?>().firstWhere(
                (profile) => profile?.relationship.toLowerCase() == 'self',
                orElse: () => null,
              );
      if (selfProfile != null &&
          _session.activeProfileId.value == selfProfile.id) {
        await _session.selectProfile(
          profileId: selfProfile.id,
          profileName: selfProfile.name,
        );
      }

      try {
        await _socialProvider.upsertAppUser(updatedUser);
      } catch (_) {
        // Name sync should not block the local rename.
      }

      Get.back<void>();
    } finally {
      isUpdatingName.value = false;
    }
  }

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

  String personalHeightLabel() {
    if (selectedHeightUnit.value == 'cm') {
      return '${selectedHeightValue.value.round()} cm';
    }
    final totalInches = (selectedHeightValue.value * 12).round();
    final feet = totalInches ~/ 12;
    final inches = totalInches % 12;
    return '$feet\'$inches"';
  }

  String personalWeightLabel() => '${selectedWeightValue.value.round()} kg';

  String dateOfBirthLabel(DateTime value) {
    return '${value.day}/${value.month}/${value.year}';
  }

  double _feetToCm(double feet) => feet * 30.48;

  double _cmToFeet(double cm) => cm / 30.48;

  Future<void> savePersonalDetails() async {
    final currentProfile = activeProfile;
    if (currentProfile == null) {
      Get.snackbar('Personal details', 'No active profile found.');
      return;
    }

    final trimmedName = detailsNameController.text.trim();
    final trimmedCountry = detailsCountryController.text.trim();
    final dob = selectedDateOfBirth.value;

    if (trimmedName.isEmpty) {
      Get.snackbar('Personal details', 'Enter your name.');
      return;
    }
    if (dob == null) {
      Get.snackbar('Personal details', 'Select your date of birth.');
      return;
    }
    if (trimmedCountry.isEmpty) {
      Get.snackbar('Personal details', 'Enter your country.');
      return;
    }
    if (selectedGender.value.isEmpty) {
      Get.snackbar('Personal details', 'Select your gender.');
      return;
    }

    final heightCm = selectedHeightUnit.value == 'ft'
        ? _feetToCm(selectedHeightValue.value)
        : selectedHeightValue.value;
    final weightKg = selectedWeightValue.value;

    isUpdatingDetails.value = true;
    try {
      final updatedUser = await _repository.updateProfileDetails(
        userId: _session.userId.value,
        profileId: currentProfile.id,
        name: trimmedName,
        heightCm: double.parse(heightCm.toStringAsFixed(1)),
        weightKg: double.parse(weightKg.toStringAsFixed(1)),
        heightDisplayUnit: selectedHeightUnit.value,
        dateOfBirth: dob,
        country: trimmedCountry,
        gender: selectedGender.value,
      );
      user.value = updatedUser;
      await _session.updateAccountName(updatedUser.name);

      final updatedProfile =
          updatedUser.profiles.cast<AccountProfileModel?>().firstWhere(
                (profile) => profile?.id == currentProfile.id,
                orElse: () => null,
              );
      if (updatedProfile != null &&
          _session.activeProfileId.value == updatedProfile.id) {
        await _session.selectProfile(
          profileId: updatedProfile.id,
          profileName: updatedProfile.name,
        );
      }

      try {
        await _socialProvider.upsertAppUser(updatedUser);
      } catch (_) {
        // Directory sync should not block the update.
      }

      Get.back<void>();
    } finally {
      isUpdatingDetails.value = false;
    }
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

  Future<void> confirmDeleteAccount() async {
    if (isDeletingAccount.value) {
      return;
    }

    final shouldDelete = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Delete account?'),
        content: const Text(
          'This will remove your account data from IMHealthee on this device and sign you out. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back<bool>(result: false),
            child: const Text('Cancel'),
          ),
          Obx(
            () => FilledButton(
              onPressed: isDeletingAccount.value
                  ? null
                  : () => Get.back<bool>(result: true),
              style: FilledButton.styleFrom(
                backgroundColor: Get.theme.colorScheme.error,
                foregroundColor: Get.theme.colorScheme.onError,
              ),
              child: const Text('Delete account'),
            ),
          ),
        ],
      ),
      barrierDismissible: !isDeletingAccount.value,
    );

    if (shouldDelete != true) {
      return;
    }

    isDeletingAccount.value = true;
    final currentUser = user.value;
    final currentUserId = _session.userId.value;

    try {
      if (currentUser != null && currentUserId.isNotEmpty) {
        await _deleteRemoteAccountData(
          userId: currentUserId,
          email: currentUser.email,
        );
        await _repository.deleteAccount(currentUserId);
      }

      await _session.logout();
      Get.offAllNamed(AppRoutes.login);
      Get.snackbar(
        'Account deleted',
        'Your IMHealthee account was deleted and you have been signed out.',
      );
    } catch (error) {
      Get.snackbar('Delete account', '$error');
    } finally {
      isDeletingAccount.value = false;
    }
  }

  Future<void> _deleteRemoteAccountData({
    required String userId,
    required String email,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();

    await _safeDelete(
      action: () => _supabase.from(AppConfig.foodLogsTable).delete().eq(
            'user_id',
            userId,
          ),
    );
    await _safeDelete(
      action: () => _supabase.from(AppConfig.stepLogsTable).delete().eq(
            'user_id',
            userId,
          ),
    );
    await _safeDelete(
      action: () => _supabase.from(AppConfig.aiInsightsTable).delete().eq(
            'user_id',
            userId,
          ),
    );
    await _safeDelete(
      action: () =>
          _supabase.from(AppConfig.subscriptionUsageTable).delete().eq(
                'user_id',
                userId,
              ),
    );
    await _safeDelete(
      action: () => _supabase.from(AppConfig.subscriptionTable).delete().eq(
            'user_id',
            userId,
          ),
    );
    await _safeDelete(
      action: () => _supabase.from(AppConfig.appUsersTable).delete().eq(
            'app_user_id',
            userId,
          ),
    );
    await _safeDelete(
      action: () =>
          _supabase.from(AppConfig.socialConnectionsTable).delete().or(
                'sender_email.eq.$normalizedEmail,recipient_email.eq.$normalizedEmail',
              ),
    );
  }

  Future<void> _safeDelete({
    required Future<dynamic> Function() action,
  }) async {
    try {
      await action();
    } catch (_) {
      // Best-effort cleanup: local deletion and sign-out should still complete.
    }
  }

  Future<void> shareProfilesAsPdf(BuildContext context) async {
    final currentUser = user.value;
    if (currentUser == null) {
      Get.snackbar('Health report', 'Profile data is still loading.');
      return;
    }
    final renderObject = context.findRenderObject();
    final shareOrigin = renderObject is RenderBox
        ? renderObject.localToGlobal(Offset.zero) & renderObject.size
        : const Rect.fromLTWH(0, 0, 1, 1);

    final selectedProfileIds = await _showProfilePickerBottomSheet(
      context,
      currentUser.profiles,
    );
    if (selectedProfileIds == null || selectedProfileIds.isEmpty) {
      return;
    }
    if (!context.mounted) {
      return;
    }

    final selectedProfiles = currentUser.profiles
        .where((profile) => selectedProfileIds.contains(profile.id))
        .toList();
    final userId = _session.userId.value;

    // Fetched once up front (none of these calls are date-scoped) — used
    // both to decide which sections actually have any data at all (so we
    // never offer, or produce, an empty section) and, after the date range
    // is chosen below, as the report content itself.
    Get.dialog(
      const Center(child: CircularProgressIndicator()),
      barrierDismissible: false,
    );
    final profileData = <String, _ProfileRawData>{};
    try {
      for (final profile in selectedProfiles) {
        final results = await Future.wait<dynamic>([
          _foodRepository.getFoodLogs(userId: userId, profileId: profile.id),
          _stepRepository.getStoredStepLogs(
            userId: userId,
            profileId: profile.id,
          ),
          _healthHubRepository.fetchAll(userId: userId, profileId: profile.id),
          _mealPlanRepository.getMealPlans(
            userId: userId,
            profileId: profile.id,
          ),
          _routinePlanRepository.getRoutinePlans(
            userId: userId,
            profileId: profile.id,
          ),
        ]);
        profileData[profile.id] = _ProfileRawData(
          foodEntries: results[0] as List<FoodEntryModel>,
          stepEntries: results[1] as List<StepEntryModel>,
          healthHub: results[2] as HealthHubBundle,
          mealPlans: results[3] as List<MealPlanModel>,
          routinePlans: results[4] as List<RoutinePlanModel>,
        );
      }
    } catch (error) {
      if (Get.isDialogOpen ?? false) {
        Get.back<void>();
      }
      Get.snackbar('Health report', 'Failed to load profile data: $error');
      return;
    }
    if (Get.isDialogOpen ?? false) {
      Get.back<void>();
    }

    final availableSections = <ReportSection>{};
    for (final data in profileData.values) {
      if (data.foodEntries.isNotEmpty) {
        availableSections.add(ReportSection.food);
      }
      if (data.stepEntries.isNotEmpty) {
        availableSections.add(ReportSection.steps);
      }
      if (data.healthHub.medicines.isNotEmpty) {
        availableSections.add(ReportSection.medicines);
      }
      if (data.healthHub.vitals.isNotEmpty) {
        availableSections.add(ReportSection.vitals);
      }
      if (data.healthHub.appointments.isNotEmpty) {
        availableSections.add(ReportSection.appointments);
      }
      if (data.healthHub.notes.isNotEmpty) {
        availableSections.add(ReportSection.records);
      }
      if (data.mealPlans.isNotEmpty) {
        availableSections.add(ReportSection.mealPlan);
      }
      if (data.routinePlans.any((plan) => plan.isActive)) {
        availableSections.add(ReportSection.routinePlan);
      }
    }

    if (availableSections.isEmpty) {
      Get.snackbar(
        'Health report',
        'No data found yet for the selected profile(s).',
      );
      return;
    }
    if (!context.mounted) {
      return;
    }

    final selectedSections = await _showSectionPickerBottomSheet(
      context,
      availableSections,
    );
    if (selectedSections == null || selectedSections.isEmpty) {
      return;
    }
    if (!context.mounted) {
      return;
    }

    final range = await _showDateRangeBottomSheet(context);
    if (range == null) {
      return;
    }

    await _exportProfilesPdf(
      profiles: selectedProfiles,
      profileData: profileData,
      sections: selectedSections,
      from: range.start,
      to: range.end,
      shareOrigin: shareOrigin,
    );
  }

  Future<Set<ReportSection>?> _showSectionPickerBottomSheet(
    BuildContext context,
    Set<ReportSection> availableSections,
  ) {
    final colors = Theme.of(context).colorScheme;
    // Ordered list so the sheet renders in a sensible, consistent order
    // rather than Set iteration order.
    final orderedSections = ReportSection.values
        .where((section) => availableSections.contains(section))
        .toList();

    return showModalBottomSheet<Set<ReportSection>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        var selected = <ReportSection>{...orderedSections};
        return StatefulBuilder(
          builder: (context, setState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                16,
                16,
                20 + MediaQuery.of(context).padding.bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'What should the report include?',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Only sections with logged data are shown here.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 12),
                  ...orderedSections.map(
                    (section) => CheckboxListTile(
                      value: selected.contains(section),
                      contentPadding: EdgeInsets.zero,
                      title: Text(section.label),
                      subtitle: Text(section.description),
                      onChanged: (checked) {
                        setState(() {
                          if (checked ?? false) {
                            selected.add(section);
                          } else {
                            selected.remove(section);
                          }
                        });
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(sheetContext).pop(),
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: () {
                            if (selected.isEmpty) {
                              Get.snackbar(
                                'Health report',
                                'Select at least one section.',
                              );
                              return;
                            }
                            Navigator.of(sheetContext).pop(selected);
                          },
                          child: const Text('Next'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<Set<String>?> _showProfilePickerBottomSheet(
    BuildContext context,
    List<AccountProfileModel> profiles,
  ) {
    final colors = Theme.of(context).colorScheme;
    final initial = <String>{
      if (_session.activeProfileId.value != null)
        _session.activeProfileId.value!,
    };

    return showModalBottomSheet<Set<String>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        var selected = <String>{...initial};
        return StatefulBuilder(
          builder: (context, setState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                16,
                16,
                20 + MediaQuery.of(context).padding.bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Share health report',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Select one or more profiles',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 12),
                  ...profiles.map(
                    (profile) => CheckboxListTile(
                      value: selected.contains(profile.id),
                      contentPadding: EdgeInsets.zero,
                      title: Text(profile.name),
                      subtitle: Text(profile.relationship),
                      onChanged: (checked) {
                        setState(() {
                          if (checked ?? false) {
                            selected.add(profile.id);
                          } else {
                            selected.remove(profile.id);
                          }
                        });
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(sheetContext).pop(),
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: () {
                            if (selected.isEmpty) {
                              Get.snackbar(
                                'Health report',
                                'Select at least one profile.',
                              );
                              return;
                            }
                            Navigator.of(sheetContext).pop(selected);
                          },
                          child: const Text('Next'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<DateTimeRange?> _showDateRangeBottomSheet(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final defaultFrom = now.subtract(const Duration(days: 30));

    return showModalBottomSheet<DateTimeRange>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        var from =
            DateTime(defaultFrom.year, defaultFrom.month, defaultFrom.day);
        var to = DateTime(now.year, now.month, now.day);

        Future<void> pickFrom(StateSetter setState) async {
          final picked = await showDatePicker(
            context: sheetContext,
            initialDate: from,
            firstDate: DateTime(now.year - 5),
            lastDate: to,
          );
          if (picked != null) {
            setState(() {
              from = DateTime(picked.year, picked.month, picked.day);
            });
          }
        }

        Future<void> pickTo(StateSetter setState) async {
          final picked = await showDatePicker(
            context: sheetContext,
            initialDate: to,
            firstDate: from,
            lastDate: DateTime(now.year + 1),
          );
          if (picked != null) {
            setState(() {
              to = DateTime(picked.year, picked.month, picked.day);
            });
          }
        }

        return StatefulBuilder(
          builder: (context, setState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                16,
                16,
                20 + MediaQuery.of(context).padding.bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Select time period',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Choose From and To dates for food logs and steps.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 14),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.date_range_outlined),
                    title: const Text('From'),
                    subtitle: Text(AppDateUtils.shortDate(from)),
                    trailing: const Icon(Icons.edit_calendar_outlined),
                    onTap: () => pickFrom(setState),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.event_outlined),
                    title: const Text('To'),
                    subtitle: Text(AppDateUtils.shortDate(to)),
                    trailing: const Icon(Icons.edit_calendar_outlined),
                    onTap: () => pickTo(setState),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(sheetContext).pop(),
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: () {
                            if (from.isAfter(to)) {
                              Get.snackbar(
                                'Health report',
                                'From date must be before To date.',
                              );
                              return;
                            }
                            Navigator.of(sheetContext).pop(
                              DateTimeRange(start: from, end: to),
                            );
                          },
                          child: const Text('Download PDF'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _exportProfilesPdf({
    required List<AccountProfileModel> profiles,
    required Map<String, _ProfileRawData> profileData,
    required Set<ReportSection> sections,
    required DateTime from,
    required DateTime to,
    required Rect shareOrigin,
  }) async {
    if (isExporting.value) return;

    final currentUser = user.value;
    if (currentUser == null) {
      Get.snackbar('Health report', 'Unable to load user data.');
      return;
    }

    final userId = _session.userId.value;
    if (userId.isEmpty) {
      Get.snackbar('Health report', 'Please log in again and try.');
      return;
    }

    isExporting.value = true;
    Get.dialog(
      const Center(child: CircularProgressIndicator()),
      barrierDismissible: false,
    );

    try {
      final bundles = <_ProfileExportBundle>[];
      for (final profile in profiles) {
        final raw = profileData[profile.id];
        if (raw == null) continue;

        final foodInRange = sections.contains(ReportSection.food)
            ? (raw.foodEntries
                .where((entry) => _isWithinRange(entry.createdAt, from, to))
                .toList()
              ..sort((a, b) => b.createdAt.compareTo(a.createdAt)))
            : const <FoodEntryModel>[];

        final stepsInRange = sections.contains(ReportSection.steps)
            ? (raw.stepEntries
                .where((entry) => _isWithinRange(entry.date, from, to))
                .toList()
              ..sort((a, b) => b.date.compareTo(a.date)))
            : const <StepEntryModel>[];

        var medicines = const <MedicineReminderModel>[];
        var vitalsInRange = const <VitalReadingModel>[];
        var medicineIntakeLogs = const <MedicineIntakeLogModel>[];
        if (sections.contains(ReportSection.medicines)) {
          medicines = raw.healthHub.medicines;
          if (medicines.isNotEmpty) {
            medicineIntakeLogs = await _healthHubRepository.getIntakeLogs(
              userId: userId,
              profileId: profile.id,
              start: from,
              end: to,
            );
          }
        }
        if (sections.contains(ReportSection.vitals)) {
          vitalsInRange = raw.healthHub.vitals
              .where((vital) => _isWithinRange(vital.loggedAt, from, to))
              .toList();
        }

        var appointmentsInRange = const <DoctorAppointmentModel>[];
        if (sections.contains(ReportSection.appointments)) {
          appointmentsInRange = raw.healthHub.appointments
              .where(
                (item) => _isWithinRange(item.appointmentAt, from, to),
              )
              .toList()
            ..sort((a, b) => a.appointmentAt.compareTo(b.appointmentAt));
        }

        var notesInRange = const <HealthRecordNoteModel>[];
        if (sections.contains(ReportSection.records)) {
          notesInRange = raw.healthHub.notes
              .where((item) => _isWithinRange(item.createdAt, from, to))
              .toList()
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        }

        var mealPlans = const <MealPlanModel>[];
        var mealPlanLogs = const <MealPlanItemLogModel>[];
        if (sections.contains(ReportSection.mealPlan) &&
            raw.mealPlans.isNotEmpty) {
          mealPlans = raw.mealPlans;
          mealPlanLogs = await _mealPlanRepository.getItemLogs(
            userId: userId,
            profileId: profile.id,
            start: from,
            end: to,
          );
        }

        var routinePlans = const <RoutinePlanModel>[];
        var routinePlanLogs = const <RoutineItemLogModel>[];
        if (sections.contains(ReportSection.routinePlan)) {
          routinePlans =
              raw.routinePlans.where((plan) => plan.isActive).toList();
          if (routinePlans.isNotEmpty) {
            routinePlanLogs = await _routinePlanRepository.getItemLogs(
              userId: userId,
              profileId: profile.id,
              start: from,
              end: to,
            );
          }
        }

        bundles.add(
          _ProfileExportBundle(
            profile: profile,
            foodEntries: foodInRange,
            stepEntries: stepsInRange,
            medicines: medicines,
            vitals: vitalsInRange,
            medicineIntakeLogs: medicineIntakeLogs,
            appointments: appointmentsInRange,
            notes: notesInRange,
            mealPlans: mealPlans,
            mealPlanLogs: mealPlanLogs,
            routinePlans: routinePlans,
            routinePlanLogs: routinePlanLogs,
          ),
        );
      }

      final file = await _buildPdfFile(
        accountUser: currentUser,
        from: from,
        to: to,
        bundles: bundles,
      );

      if (Get.isDialogOpen ?? false) {
        Get.back<void>();
      }

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          subject: 'ImHealthee health report',
          text:
              'Health report for ${AppDateUtils.shortDate(from)} to ${AppDateUtils.shortDate(to)}',
          sharePositionOrigin: shareOrigin,
        ),
      );

      Get.snackbar(
        'Health report',
        'PDF exported successfully to ${file.path}',
      );
    } catch (error) {
      if (Get.isDialogOpen ?? false) {
        Get.back<void>();
      }
      Get.snackbar('Health report', 'Failed to export PDF: $error');
    } finally {
      isExporting.value = false;
    }
  }

  Future<File> _buildPdfFile({
    required UserModel accountUser,
    required DateTime from,
    required DateTime to,
    required List<_ProfileExportBundle> bundles,
  }) async {
    final doc = pw.Document();
    final generatedAt = DateTime.now();

    doc.addPage(
      pw.MultiPage(
        margin: const pw.EdgeInsets.all(28),
        build: (context) {
          final widgets = <pw.Widget>[
            pw.Container(
              padding: const pw.EdgeInsets.all(16),
              decoration: pw.BoxDecoration(
                color: const PdfColor.fromInt(0xFF1F2937),
                borderRadius: pw.BorderRadius.circular(12),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'IMHealthee Nutrition Report',
                    style: pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 20,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 6),
                  pw.Text(
                    'Prepared for sharing with a nutritionist',
                    style: const pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 11,
                    ),
                  ),
                  pw.Text(
                    'Period: ${AppDateUtils.shortDate(from)} to ${AppDateUtils.shortDate(to)}',
                    style: const pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 11,
                    ),
                  ),
                  pw.Text(
                    'Profiles included: ${bundles.map((bundle) => bundle.profile.name).join(', ')}',
                    style: const pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 11,
                    ),
                  ),
                  pw.Text(
                    'Generated: ${_formatDateTime(generatedAt)}',
                    style: const pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 18),
            pw.Container(
              padding: const pw.EdgeInsets.all(14),
              decoration: pw.BoxDecoration(
                color: const PdfColor.fromInt(0xFFF8FAF5),
                border:
                    pw.Border.all(color: const PdfColor.fromInt(0xFFD6DDC7)),
                borderRadius: pw.BorderRadius.circular(10),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Account details',
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  pw.SizedBox(height: 8),
                  pw.Column(
                    children: [
                      pw.Row(
                        children: [
                          _detailTile('Name', accountUser.name),
                          pw.SizedBox(width: 10),
                          _detailTile('Email', accountUser.email),
                        ],
                      ),
                      pw.SizedBox(height: 10),
                      pw.Row(
                        children: [
                          _detailTile(
                            'Date of birth',
                            accountUser.dateOfBirth == null
                                ? 'Not provided'
                                : _formatDateOnly(accountUser.dateOfBirth!),
                          ),
                          pw.SizedBox(width: 10),
                          _detailTile(
                            'Age',
                            accountUser.dateOfBirth == null
                                ? 'Not provided'
                                : '${_calculateAge(accountUser.dateOfBirth!, generatedAt)} years',
                          ),
                        ],
                      ),
                      pw.SizedBox(height: 10),
                      pw.Row(
                        children: [
                          _detailTile('Height', _heightSummary(accountUser)),
                          pw.SizedBox(width: 10),
                          _detailTile(
                            'Country',
                            (accountUser.country ?? '').trim().isEmpty
                                ? 'Not provided'
                                : accountUser.country!.trim(),
                          ),
                        ],
                      ),
                      pw.SizedBox(height: 10),
                      pw.Row(
                        children: [
                          _detailTile(
                            'Gender',
                            (accountUser.gender ?? '').trim().isEmpty
                                ? 'Not provided'
                                : accountUser.gender!.trim(),
                          ),
                          pw.SizedBox(width: 10),
                          _detailTile(
                            'Report range',
                            '${AppDateUtils.shortDate(from)} to ${AppDateUtils.shortDate(to)}',
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 18),
          ];

          for (final bundle in bundles) {
            final totalSteps = bundle.stepEntries.fold<int>(
              0,
              (sum, entry) => sum + entry.steps,
            );
            final avgSteps = bundle.stepEntries.isEmpty
                ? 0
                : totalSteps ~/ bundle.stepEntries.length;
            final mealEntries =
                bundle.foodEntries.where((entry) => !entry.isDrink).toList();
            final drinkEntries =
                bundle.foodEntries.where((entry) => entry.isDrink).toList();
            final nutritionTotals =
                NutritionTotalsEstimator.fromEntries(bundle.foodEntries);
            final targets =
                NutritionTargetsCalculator.forProfile(bundle.profile);
            final reportDays = _daysInclusive(from, to);
            final waterMl = drinkEntries.fold<int>(
              0,
              (sum, entry) => entry.drinkTags.contains('hydration')
                  ? sum + (entry.drinkAmountMl ?? 0)
                  : sum,
            );
            final drinkTotals = _drinkPdfSummaries(drinkEntries);
            final dailyGroups = _groupFoodEntriesByDay(bundle.foodEntries);

            widgets.addAll([
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: pw.BoxDecoration(
                  color: const PdfColor.fromInt(0xFFF3F4F6),
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      '${bundle.profile.name} (${bundle.profile.relationship})',
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    pw.Text(
                      '${mealEntries.length} meals | ${drinkEntries.length} drinks | ${bundle.stepEntries.length} step days',
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 10),
              if (bundle.stepEntries.isNotEmpty) ...[
                pw.Row(
                  children: [
                    _summaryTile('Total Steps', '$totalSteps'),
                    pw.SizedBox(width: 8),
                    _summaryTile('Avg/Day', '$avgSteps'),
                    pw.SizedBox(width: 8),
                    _summaryTile('Meals', '${mealEntries.length}'),
                  ],
                ),
                pw.SizedBox(height: 8),
              ],
              if (bundle.foodEntries.isNotEmpty) ...[
                pw.Row(
                  children: [
                    _summaryTile(
                      'Calories',
                      _targetPdfLabel(
                        actual: nutritionTotals.caloriesKcal,
                        target: targets?.caloriesKcal,
                        multiplier: reportDays,
                        unit: 'kcal',
                      ),
                    ),
                    pw.SizedBox(width: 8),
                    _summaryTile(
                      'Protein',
                      _targetPdfLabel(
                        actual: nutritionTotals.proteinGrams,
                        target: targets?.proteinGrams,
                        multiplier: reportDays,
                        unit: 'g',
                      ),
                    ),
                    pw.SizedBox(width: 8),
                    _summaryTile(
                      'Carbs',
                      _targetPdfLabel(
                        actual: nutritionTotals.carbsGrams,
                        target: targets?.carbsGrams,
                        multiplier: reportDays,
                        unit: 'g',
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 8),
                pw.Row(
                  children: [
                    _summaryTile(
                      'Fat',
                      _targetPdfLabel(
                        actual: nutritionTotals.fatGrams,
                        target: targets?.fatGrams,
                        multiplier: reportDays,
                        unit: 'g',
                      ),
                    ),
                    pw.SizedBox(width: 8),
                    _summaryTile(
                      'Water',
                      _targetPdfLabel(
                        actual: waterMl,
                        target: targets?.waterMl,
                        multiplier: reportDays,
                        unit: 'ml',
                        amount: true,
                      ),
                    ),
                    pw.SizedBox(width: 8),
                    _summaryTile('Drinks', '${drinkEntries.length}'),
                  ],
                ),
                pw.SizedBox(height: 12),
              ],
            ]);

            if (dailyGroups.isNotEmpty) {
              widgets.addAll([
                pw.Text(
                  'Daily Nutrition Summary',
                  style: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
                pw.SizedBox(height: 6),
              ]);
              widgets.add(
                pw.TableHelper.fromTextArray(
                  headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  cellStyle: const pw.TextStyle(fontSize: 8),
                  headerDecoration: const pw.BoxDecoration(
                    color: PdfColors.grey200,
                  ),
                  headers: const [
                    'Date',
                    'Meals',
                    'Drinks',
                    'Calories A/R',
                    'Protein A/R',
                    'Carbs A/R',
                    'Fat A/R',
                    'Water A/R',
                  ],
                  data: dailyGroups.entries.map((item) {
                    final totals =
                        NutritionTotalsEstimator.fromEntries(item.value);
                    final dayDrinks =
                        item.value.where((entry) => entry.isDrink).toList();
                    final dayWater = dayDrinks.fold<int>(
                      0,
                      (sum, entry) => entry.drinkTags.contains('hydration')
                          ? sum + (entry.drinkAmountMl ?? 0)
                          : sum,
                    );
                    return [
                      AppDateUtils.shortDate(item.key),
                      totals.mealCount.toString(),
                      totals.drinkCount.toString(),
                      _targetPdfLabel(
                        actual: totals.caloriesKcal,
                        target: targets?.caloriesKcal,
                        multiplier: 1,
                        unit: 'kcal',
                      ),
                      _targetPdfLabel(
                        actual: totals.proteinGrams,
                        target: targets?.proteinGrams,
                        multiplier: 1,
                        unit: 'g',
                      ),
                      _targetPdfLabel(
                        actual: totals.carbsGrams,
                        target: targets?.carbsGrams,
                        multiplier: 1,
                        unit: 'g',
                      ),
                      _targetPdfLabel(
                        actual: totals.fatGrams,
                        target: targets?.fatGrams,
                        multiplier: 1,
                        unit: 'g',
                      ),
                      _targetPdfLabel(
                        actual: dayWater,
                        target: targets?.waterMl,
                        multiplier: 1,
                        unit: 'ml',
                        amount: true,
                      ),
                    ];
                  }).toList(),
                ),
              );
            }

            if (drinkTotals.isNotEmpty) {
              widgets.addAll([
                pw.SizedBox(height: 12),
                pw.Text(
                  'Drink Intake Breakdown',
                  style: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
                pw.SizedBox(height: 6),
              ]);
              widgets.add(
                pw.TableHelper.fromTextArray(
                  headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  cellStyle: const pw.TextStyle(fontSize: 9),
                  headerDecoration: const pw.BoxDecoration(
                    color: PdfColors.grey200,
                  ),
                  headers: const ['Drink', 'Total intake', 'Logs'],
                  data: drinkTotals
                      .map(
                        (item) => [
                          item.name,
                          _amountLabel(item.amountMl),
                          item.count.toString(),
                        ],
                      )
                      .toList(),
                ),
              );
            }

            if (bundle.stepEntries.isNotEmpty) {
              widgets.addAll([
                pw.SizedBox(height: 12),
                pw.Text(
                  'Step Logs',
                  style: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
                pw.SizedBox(height: 6),
              ]);
              widgets.add(
                pw.TableHelper.fromTextArray(
                  headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  cellStyle: const pw.TextStyle(fontSize: 9),
                  headerDecoration: const pw.BoxDecoration(
                    color: PdfColors.grey200,
                  ),
                  headers: const ['Date', 'Steps', 'Calories'],
                  data: bundle.stepEntries
                      .map(
                        (entry) => [
                          AppDateUtils.shortDate(entry.date),
                          entry.steps.toString(),
                          '${entry.caloriesBurned} kcal',
                        ],
                      )
                      .toList(),
                ),
              );
            }

            if (bundle.foodEntries.isNotEmpty) {
              widgets.addAll([
                pw.SizedBox(height: 12),
                pw.Text(
                  'Meal And Drink Logs In Selected Dates',
                  style: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
                pw.SizedBox(height: 6),
              ]);
              widgets.add(
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: bundle.foodEntries.map((entry) {
                    final entryTotals =
                        NutritionTotalsEstimator.fromEntries([entry]);
                    final text = entry.displayText;
                    final description = text.isEmpty
                        ? entry.isDrink
                            ? 'Drink entry'
                            : 'Photo food entry'
                        : text;
                    final hasImage =
                        entry.imageUrl != null && entry.imageUrl!.isNotEmpty;
                    return pw.Container(
                      margin: const pw.EdgeInsets.only(bottom: 6),
                      padding: const pw.EdgeInsets.all(10),
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(color: PdfColors.grey300),
                        borderRadius: pw.BorderRadius.circular(6),
                      ),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Row(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              pw.Expanded(
                                child: pw.Column(
                                  crossAxisAlignment:
                                      pw.CrossAxisAlignment.start,
                                  children: [
                                    pw.Text(
                                      description,
                                      style: pw.TextStyle(
                                        fontSize: 10,
                                        fontWeight: pw.FontWeight.bold,
                                      ),
                                    ),
                                    pw.SizedBox(height: 4),
                                    pw.Text(
                                      '${entry.isDrink ? 'Drink' : 'Meal'} time: ${AppDateUtils.foodLogPeriodLabel(entry.createdAt)}',
                                      style: const pw.TextStyle(fontSize: 9),
                                    ),
                                    pw.SizedBox(height: 3),
                                    pw.Text(
                                      'Nutrition estimate: ${entryTotals.caloriesKcal} kcal | Protein ${entryTotals.proteinGrams} g | Carbs ${entryTotals.carbsGrams} g | Fat ${entryTotals.fatGrams} g',
                                      style: const pw.TextStyle(fontSize: 9),
                                    ),
                                    if (entry.isDrink)
                                      pw.Padding(
                                        padding:
                                            const pw.EdgeInsets.only(top: 3),
                                        child: pw.Text(
                                          'Drink detail: ${entry.drinkName ?? 'Drink'} | Amount ${entry.amountLabel.isEmpty ? 'Not provided' : entry.amountLabel}${entry.drinkTags.isEmpty ? '' : ' | Tags ${entry.drinkTags.join(', ')}'}',
                                          style:
                                              const pw.TextStyle(fontSize: 9),
                                        ),
                                      ),
                                    if (hasImage)
                                      pw.Padding(
                                        padding:
                                            const pw.EdgeInsets.only(top: 4),
                                        child: pw.Text(
                                          'Photo attached in app log',
                                          style:
                                              const pw.TextStyle(fontSize: 9),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              pw.SizedBox(width: 12),
                              pw.Text(
                                _formatDateTime(entry.createdAt),
                                style: const pw.TextStyle(fontSize: 9),
                              ),
                            ],
                          ),
                          if (entry.displayText.isNotEmpty && hasImage)
                            pw.Padding(
                              padding: const pw.EdgeInsets.only(top: 6),
                              child: pw.Text(
                                'Description: ${entry.displayText}',
                                style: const pw.TextStyle(fontSize: 9),
                              ),
                            ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              );
            }

            if (bundle.vitals.isNotEmpty ||
                bundle.medicineIntakeLogs.isNotEmpty ||
                bundle.appointments.isNotEmpty ||
                bundle.notes.isNotEmpty) {
              widgets.addAll([
                pw.SizedBox(height: 12),
                pw.Text(
                  'Health Hub',
                  style: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
                pw.SizedBox(height: 6),
              ]);

              if (bundle.vitals.isNotEmpty) {
                final sortedVitals = bundle.vitals.toList()
                  ..sort((a, b) => b.loggedAt.compareTo(a.loggedAt));
                widgets.addAll([
                  pw.Text(
                    'Vitals',
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      fontSize: 10,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.TableHelper.fromTextArray(
                    headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    cellStyle: const pw.TextStyle(fontSize: 9),
                    headerDecoration: const pw.BoxDecoration(
                      color: PdfColors.grey200,
                    ),
                    headers: const ['Date', 'Type', 'Reading', 'Notes'],
                    data: sortedVitals
                        .map(
                          (vital) => [
                            _formatDateTime(vital.loggedAt),
                            vital.type,
                            vital.secondValue.trim().isEmpty
                                ? vital.value
                                : '${vital.value}/${vital.secondValue}',
                            vital.notes.trim().isEmpty ? '-' : vital.notes,
                          ],
                        )
                        .toList(),
                  ),
                  pw.SizedBox(height: 10),
                ]);
              }

              if (bundle.appointments.isNotEmpty) {
                widgets.addAll([
                  pw.Text(
                    'Doctor visits',
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      fontSize: 10,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.TableHelper.fromTextArray(
                    headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    cellStyle: const pw.TextStyle(fontSize: 9),
                    headerDecoration: const pw.BoxDecoration(
                      color: PdfColors.grey200,
                    ),
                    headers: const ['Date', 'Doctor', 'Reason', 'Notes'],
                    data: bundle.appointments
                        .map(
                          (item) => [
                            _formatDateTime(item.appointmentAt),
                            item.doctorName,
                            item.reason.trim().isEmpty ? '-' : item.reason,
                            item.notes.trim().isEmpty ? '-' : item.notes,
                          ],
                        )
                        .toList(),
                  ),
                  pw.SizedBox(height: 10),
                ]);
              }

              if (bundle.notes.isNotEmpty) {
                widgets.addAll([
                  pw.Text(
                    'Reports & notes',
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      fontSize: 10,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.TableHelper.fromTextArray(
                    headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    cellStyle: const pw.TextStyle(fontSize: 9),
                    headerDecoration: const pw.BoxDecoration(
                      color: PdfColors.grey200,
                    ),
                    headers: const ['Date', 'Type', 'Title', 'Details', 'Files'],
                    data: bundle.notes
                        .map(
                          (item) => [
                            _formatDateTime(item.createdAt),
                            item.type,
                            item.title.trim().isEmpty ? '-' : item.title,
                            item.body.trim().isEmpty ? '-' : item.body,
                            item.attachmentUrls.isEmpty
                                ? '-'
                                : '${item.attachmentUrls.length} attached',
                          ],
                        )
                        .toList(),
                  ),
                  pw.SizedBox(height: 10),
                ]);
              }

              if (bundle.medicineIntakeLogs.isNotEmpty) {
                final medicinesById = {
                  for (final medicine in bundle.medicines)
                    medicine.id: medicine,
                };
                final sortedLogs = bundle.medicineIntakeLogs.toList()
                  ..sort((a, b) => b.logDate.compareTo(a.logDate));
                widgets.addAll([
                  pw.Text(
                    'Medicine intake',
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      fontSize: 10,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.TableHelper.fromTextArray(
                    headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    cellStyle: const pw.TextStyle(fontSize: 9),
                    headerDecoration: const pw.BoxDecoration(
                      color: PdfColors.grey200,
                    ),
                    headers: const [
                      'Date',
                      'Medicine',
                      'Dose',
                      'Status',
                      'Reason / note',
                    ],
                    data: sortedLogs.map((log) {
                      final medicine = medicinesById[log.medicineId];
                      MedicineDoseModel? dose;
                      if (medicine != null) {
                        for (final candidate in medicine.doses) {
                          if (candidate.id == log.doseId) {
                            dose = candidate;
                            break;
                          }
                        }
                      }
                      // An as-needed dose has no scheduled slot to name, and
                      // its note is the part a doctor actually reads — why it
                      // was needed, not whether a schedule was followed.
                      return [
                        AppDateUtils.shortDate(log.logDate),
                        medicine?.name ?? 'Medicine',
                        log.isAsNeeded ? 'As needed' : (dose?.label ?? '-'),
                        log.isAsNeeded ? 'taken' : log.status,
                        log.note.isEmpty ? '-' : log.note,
                      ];
                    }).toList(),
                  ),
                ]);
              }
            }

            if (bundle.mealPlans.isNotEmpty) {
              widgets.addAll([
                pw.SizedBox(height: 12),
                pw.Text(
                  'Meal Plan',
                  style: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
                pw.SizedBox(height: 6),
              ]);
              for (final plan in bundle.mealPlans) {
                final planLogs = bundle.mealPlanLogs
                    .where((log) => log.planId == plan.id)
                    .toList();
                final followed =
                    planLogs.where((log) => log.isFollowed).length;
                widgets.addAll([
                  pw.Text(
                    plan.purpose.trim().isEmpty
                        ? plan.title
                        : '${plan.title} (${plan.purpose})',
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      fontSize: 10,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'Followed in selected period: $followed / '
                    '${planLogs.length}',
                    style: const pw.TextStyle(fontSize: 9),
                  ),
                  pw.SizedBox(height: 6),
                  pw.TableHelper.fromTextArray(
                    headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    cellStyle: const pw.TextStyle(fontSize: 9),
                    headerDecoration: const pw.BoxDecoration(
                      color: PdfColors.grey200,
                    ),
                    headers: const ['Time', 'Meal', 'Description'],
                    data: plan.items
                        .map(
                          (item) => [
                            '${item.hour.toString().padLeft(2, '0')}:'
                                '${item.minute.toString().padLeft(2, '0')}',
                            item.mealType,
                            item.description,
                          ],
                        )
                        .toList(),
                  ),
                  pw.SizedBox(height: 10),
                ]);
              }
            }

            if (bundle.routinePlans.isNotEmpty) {
              widgets.addAll([
                pw.SizedBox(height: 12),
                pw.Text(
                  'Routine Plan',
                  style: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
                pw.SizedBox(height: 6),
              ]);
              for (final plan in bundle.routinePlans) {
                final planLogs = bundle.routinePlanLogs
                    .where((log) => log.planId == plan.id)
                    .toList();
                final done = planLogs.where((log) => log.status == 'done').length;
                widgets.addAll([
                  pw.Text(
                    '${plan.title} (${plan.mode})',
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      fontSize: 10,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'Done in selected period: $done / ${planLogs.length}',
                    style: const pw.TextStyle(fontSize: 9),
                  ),
                  pw.SizedBox(height: 6),
                  pw.TableHelper.fromTextArray(
                    headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    cellStyle: const pw.TextStyle(fontSize: 9),
                    headerDecoration: const pw.BoxDecoration(
                      color: PdfColors.grey200,
                    ),
                    headers: const ['Time', 'Activity', 'Title'],
                    data: plan.items
                        .map(
                          (item) => [
                            '${item.hour.toString().padLeft(2, '0')}:'
                                '${item.minute.toString().padLeft(2, '0')} - '
                                '${item.endHour.toString().padLeft(2, '0')}:'
                                '${item.endMinute.toString().padLeft(2, '0')}',
                            item.activityType,
                            item.title,
                          ],
                        )
                        .toList(),
                  ),
                  pw.SizedBox(height: 10),
                ]);
              }
            }

            widgets.add(pw.SizedBox(height: 16));
          }

          return widgets;
        },
      ),
    );

    final directory = await getApplicationDocumentsDirectory();
    final exportDirectory = Directory('${directory.path}/exports');
    if (!await exportDirectory.exists()) {
      await exportDirectory.create(recursive: true);
    }

    final stamp =
        '${generatedAt.year}${generatedAt.month.toString().padLeft(2, '0')}${generatedAt.day.toString().padLeft(2, '0')}_${generatedAt.hour.toString().padLeft(2, '0')}${generatedAt.minute.toString().padLeft(2, '0')}';
    final file = File('${exportDirectory.path}/imhealthee_report_$stamp.pdf');
    await file.writeAsBytes(await doc.save(), flush: true);
    return file;
  }

  bool _isWithinRange(DateTime value, DateTime from, DateTime to) {
    final start = DateTime(from.year, from.month, from.day);
    final end = DateTime(to.year, to.month, to.day, 23, 59, 59, 999);
    return !value.isBefore(start) && !value.isAfter(end);
  }

  static String _formatDateTime(DateTime value) {
    final date = AppDateUtils.shortDate(value);
    final time = AppDateUtils.shortTime(value);
    return '$date $time';
  }

  static String _formatDateOnly(DateTime value) {
    return '${value.day}/${value.month}/${value.year}';
  }

  static int _calculateAge(DateTime dateOfBirth, DateTime today) {
    var age = today.year - dateOfBirth.year;
    final birthdayPassed = today.month > dateOfBirth.month ||
        (today.month == dateOfBirth.month && today.day >= dateOfBirth.day);
    if (!birthdayPassed) {
      age--;
    }
    return age;
  }

  static String _heightSummary(UserModel user) {
    final heightCm = user.heightCm;
    if (heightCm == null) {
      return 'Not provided';
    }
    if (user.heightDisplayUnit == 'ft') {
      final totalInches = (heightCm / 2.54).round();
      final feet = totalInches ~/ 12;
      final inches = totalInches % 12;
      return '$feet\'$inches"';
    }
    return '${heightCm.round()} cm';
  }

  static pw.Widget _summaryTile(String label, String value) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(8),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: PdfColors.grey300),
          borderRadius: pw.BorderRadius.circular(6),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(label, style: const pw.TextStyle(fontSize: 9)),
            pw.SizedBox(height: 4),
            pw.Text(
              value,
              style: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  static pw.Widget _detailTile(String label, String value) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(8),
        decoration: pw.BoxDecoration(
          color: PdfColors.white,
          border: pw.Border.all(color: PdfColors.grey300),
          borderRadius: pw.BorderRadius.circular(6),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              label,
              style: const pw.TextStyle(fontSize: 8),
            ),
            pw.SizedBox(height: 3),
            pw.Text(
              value,
              style: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }

  static List<_DrinkPdfSummary> _drinkPdfSummaries(
    List<FoodEntryModel> entries,
  ) {
    final summaries = <String, _DrinkPdfSummary>{};
    for (final entry in entries) {
      final rawName = (entry.drinkName ?? entry.text ?? 'Drink').trim();
      final name = rawName.isEmpty ? 'Drink' : rawName;
      final existing = summaries[name];
      summaries[name] = _DrinkPdfSummary(
        name: name,
        amountMl: (existing?.amountMl ?? 0) + (entry.drinkAmountMl ?? 0),
        count: (existing?.count ?? 0) + 1,
      );
    }
    final sorted = summaries.values.toList()
      ..sort((a, b) => b.amountMl.compareTo(a.amountMl));
    return sorted;
  }

  static Map<DateTime, List<FoodEntryModel>> _groupFoodEntriesByDay(
    List<FoodEntryModel> entries,
  ) {
    final groups = <DateTime, List<FoodEntryModel>>{};
    for (final entry in entries) {
      final key = DateTime(
        entry.createdAt.year,
        entry.createdAt.month,
        entry.createdAt.day,
      );
      groups.putIfAbsent(key, () => <FoodEntryModel>[]).add(entry);
    }
    final sortedKeys = groups.keys.toList()..sort((a, b) => b.compareTo(a));
    return {
      for (final key in sortedKeys) key: groups[key]!,
    };
  }

  static String _amountLabel(int amountMl) {
    if (amountMl >= 1000) {
      return '${(amountMl / 1000).toStringAsFixed(amountMl % 1000 == 0 ? 0 : 1)} L';
    }
    return '$amountMl ml';
  }

  static int _daysInclusive(DateTime from, DateTime to) {
    final start = DateTime(from.year, from.month, from.day);
    final end = DateTime(to.year, to.month, to.day);
    return end.difference(start).inDays + 1;
  }

  static String _targetPdfLabel({
    required int actual,
    required int? target,
    required int multiplier,
    required String unit,
    bool amount = false,
  }) {
    if (amount) {
      if (target == null) {
        return _amountLabel(actual);
      }
      final required = target * multiplier;
      return '${_amountLabel(actual)} / ${_amountLabel(required)}';
    }
    if (target == null) {
      return '$actual $unit';
    }
    final required = target * multiplier;
    return '$actual / $required $unit';
  }

  @override
  void onClose() {
    editNameController.dispose();
    detailsNameController.dispose();
    detailsCountryController.dispose();
    super.onClose();
  }
}

class _ProfilePersonalDetailsView extends GetView<ProfileController> {
  const _ProfilePersonalDetailsView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Get.theme.scaffoldBackgroundColor,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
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
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Personal details',
              style: Get.textTheme.headlineLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Update your name, height, weight, date of birth, country, and gender.',
              style: Get.textTheme.bodyLarge?.copyWith(height: 1.4),
            ),
            const SizedBox(height: 22),
            TextField(
              controller: controller.detailsNameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Your name',
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
            ),
            const SizedBox(height: 16),
            Obx(
              () => Row(
                children: [
                  Expanded(
                    child: _DetailsSelectionPill(
                      label: 'cm',
                      isSelected: controller.selectedHeightUnit.value == 'cm',
                      onTap: () => controller.updateHeightUnit('cm'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _DetailsSelectionPill(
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
                'Height: ${controller.personalHeightLabel()}',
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
                'Weight: ${controller.personalWeightLabel()}',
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
                              : controller.dateOfBirthLabel(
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
            CountryPickerField(
              controller: controller.detailsCountryController,
            ),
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
                    child: _DetailsSelectionPill(
                      label: 'Male',
                      isSelected: controller.selectedGender.value == 'Male',
                      onTap: () => controller.selectedGender.value = 'Male',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _DetailsSelectionPill(
                      label: 'Female',
                      isSelected: controller.selectedGender.value == 'Female',
                      onTap: () => controller.selectedGender.value = 'Female',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _DetailsSelectionPill(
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
                  onPressed: controller.isUpdatingDetails.value
                      ? null
                      : controller.savePersonalDetails,
                  child: controller.isUpdatingDetails.value
                      ? const SizedBox(
                          width: 18,
                          height: 18,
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
    );
  }
}

class _DetailsSelectionPill extends StatelessWidget {
  const _DetailsSelectionPill({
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

class _ProfileExportBundle {
  const _ProfileExportBundle({
    required this.profile,
    required this.foodEntries,
    required this.stepEntries,
    this.medicines = const [],
    this.vitals = const [],
    this.medicineIntakeLogs = const [],
    this.appointments = const [],
    this.notes = const [],
    this.mealPlans = const [],
    this.mealPlanLogs = const [],
    this.routinePlans = const [],
    this.routinePlanLogs = const [],
  });

  final AccountProfileModel profile;
  final List<FoodEntryModel> foodEntries;
  final List<StepEntryModel> stepEntries;
  final List<MedicineReminderModel> medicines;
  final List<VitalReadingModel> vitals;
  final List<MedicineIntakeLogModel> medicineIntakeLogs;
  final List<DoctorAppointmentModel> appointments;
  final List<HealthRecordNoteModel> notes;
  final List<MealPlanModel> mealPlans;
  final List<MealPlanItemLogModel> mealPlanLogs;
  final List<RoutinePlanModel> routinePlans;
  final List<RoutineItemLogModel> routinePlanLogs;
}

class _DrinkPdfSummary {
  const _DrinkPdfSummary({
    required this.name,
    required this.amountMl,
    required this.count,
  });

  final String name;
  final int amountMl;
  final int count;
}
