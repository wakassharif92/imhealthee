import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/app_config.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/services/session_service.dart';
import '../../../data/providers/social_provider.dart';
import '../../../data/models/account_profile_model.dart';
import '../../../data/models/food_entry_model.dart';
import '../../../data/models/step_entry_model.dart';
import '../../../data/repositories/food_repository.dart';
import '../../../data/repositories/step_repository.dart';
import '../../../core/services/theme_service.dart';
import '../../../data/models/user_model.dart';
import '../../../data/repositories/user_repository.dart';
import '../../../routes/app_routes.dart';
import '../views/subscription_view.dart';
import 'subscription_controller.dart';

class ProfileController extends GetxController {
  final _repository = Get.find<UserRepository>();
  final _foodRepository = Get.find<FoodRepository>();
  final _stepRepository = Get.find<StepRepository>();
  final _socialProvider = Get.find<SocialProvider>();
  final _session = Get.find<SessionService>();
  final themeService = Get.find<ThemeService>();
  final _supabase = Supabase.instance.client;

  final Rxn<UserModel> user = Rxn<UserModel>();
  final isPublic = false.obs;
  final isLoading = false.obs;
  final isExporting = false.obs;
  final isUpdatingName = false.obs;
  final isUpdatingDetails = false.obs;
  final isDeletingAccount = false.obs;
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
    final shouldLogout = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Log out?'),
        content: const Text('Do you want to log out of your account?'),
        actions: [
          TextButton(
            onPressed: () => Get.back<bool>(result: false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Get.back<bool>(result: true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );

    if (shouldLogout != true) {
      return;
    }

    await _session.logout();
    Get.offAllNamed(AppRoutes.login);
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
      Get.snackbar('Share profile', 'Profile data is still loading.');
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

    final range = await _showDateRangeBottomSheet(context);
    if (range == null) {
      return;
    }

    await _exportProfilesPdf(
      profileIds: selectedProfileIds,
      from: range.start,
      to: range.end,
      shareOrigin: shareOrigin,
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
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Share profiles as PDF',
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
                                'Share profile',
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
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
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
                                'Share profile',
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
    required Set<String> profileIds,
    required DateTime from,
    required DateTime to,
    required Rect shareOrigin,
  }) async {
    if (isExporting.value) return;

    final currentUser = user.value;
    if (currentUser == null) {
      Get.snackbar('Share profile', 'Unable to load user data.');
      return;
    }

    final userId = _session.userId.value;
    if (userId.isEmpty) {
      Get.snackbar('Share profile', 'Please log in again and try.');
      return;
    }

    isExporting.value = true;
    Get.dialog(
      const Center(child: CircularProgressIndicator()),
      barrierDismissible: false,
    );

    try {
      final selectedProfiles = currentUser.profiles
          .where((profile) => profileIds.contains(profile.id))
          .toList();

      final bundles = <_ProfileExportBundle>[];
      for (final profile in selectedProfiles) {
        final foodEntries = await _foodRepository.getFoodLogs(
          userId: userId,
          profileId: profile.id,
        );
        final foodInRange = foodEntries
            .where((entry) => _isWithinRange(entry.createdAt, from, to))
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

        final stepEntries = await _stepRepository.getStepLogsInRange(
          userId: userId,
          profileId: profile.id,
          from: from,
          to: to,
        );

        bundles.add(
          _ProfileExportBundle(
            profile: profile,
            foodEntries: foodInRange,
            stepEntries: stepEntries,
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
          subject: 'ImHealthee profile report',
          text:
              'Health report for ${AppDateUtils.shortDate(from)} to ${AppDateUtils.shortDate(to)}',
          sharePositionOrigin: shareOrigin,
        ),
      );

      Get.snackbar(
        'Share profile',
        'PDF exported successfully to ${file.path}',
      );
    } catch (error) {
      if (Get.isDialogOpen ?? false) {
        Get.back<void>();
      }
      Get.snackbar('Share profile', 'Failed to export PDF: $error');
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
                color: PdfColor.fromInt(0xFF1F2937),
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
                color: PdfColor.fromInt(0xFFF8FAF5),
                border: pw.Border.all(color: PdfColor.fromInt(0xFFD6DDC7)),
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

            widgets.addAll([
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromInt(0xFFF3F4F6),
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
                      '${bundle.foodEntries.length} food logs | ${bundle.stepEntries.length} step days',
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 10),
              pw.Row(
                children: [
                  _summaryTile('Total Steps', '$totalSteps'),
                  pw.SizedBox(width: 8),
                  _summaryTile('Avg/Day', '$avgSteps'),
                  pw.SizedBox(width: 8),
                  _summaryTile('Food Entries', '${bundle.foodEntries.length}'),
                ],
              ),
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

            if (bundle.stepEntries.isEmpty) {
              widgets.add(
                pw.Text(
                  'No step logs in selected period.',
                  style: const pw.TextStyle(fontSize: 10),
                ),
              );
            } else {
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

            widgets.addAll([
              pw.SizedBox(height: 12),
              pw.Text(
                'Food Logs In Selected Dates',
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 12,
                ),
              ),
              pw.SizedBox(height: 6),
            ]);

            if (bundle.foodEntries.isEmpty) {
              widgets.add(
                pw.Text(
                  'No food logs in selected period.',
                  style: const pw.TextStyle(fontSize: 10),
                ),
              );
            } else {
              widgets.add(
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: bundle.foodEntries.map((entry) {
                    final text = (entry.text ?? '').trim();
                    final description =
                        text.isEmpty ? 'Photo food entry' : text;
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
                                      'Meal time: ${AppDateUtils.foodLogPeriodLabel(entry.createdAt)}',
                                      style: const pw.TextStyle(fontSize: 9),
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
                          if ((entry.text ?? '').trim().isNotEmpty && hasImage)
                            pw.Padding(
                              padding: const pw.EdgeInsets.only(top: 6),
                              child: pw.Text(
                                'Description: ${(entry.text ?? '').trim()}',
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
            TextField(
              controller: controller.detailsCountryController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Country',
                prefixIcon: Icon(Icons.public),
              ),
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
  });

  final AccountProfileModel profile;
  final List<FoodEntryModel> foodEntries;
  final List<StepEntryModel> stepEntries;
}
