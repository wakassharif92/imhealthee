import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/services/app_review_service.dart';
import '../../../core/services/session_service.dart';
import '../../../core/services/hydration_environment_service.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_loader.dart';
import '../../../data/models/account_profile_model.dart';
import '../../../data/models/nutrition_targets_model.dart';
import '../controllers/profile_controller.dart';
import 'notification_settings_view.dart';

class ProfileView extends GetView<ProfileController> {
  const ProfileView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final session = Get.find<SessionService>();
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Obx(() {
          if (controller.isLoading.value) return const AppLoader();
          final user = controller.user.value;
          if (user == null) return const SizedBox.shrink();
          final activeProfile = controller.activeProfile ?? user.profiles.first;
          final hydrationEnvironment = Get.find<HydrationEnvironmentService>();
          final nutritionTargets = NutritionTargetsCalculator.forProfile(
            activeProfile,
            locationClimateAdjustmentMlPerKg:
                hydrationEnvironment.waterAdjustmentMlPerKg,
          );

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Padding(
                padding: EdgeInsets.only(bottom: 20),
                // child: PageTitleTab(
                //   title: 'Profile',
                //   icon: Icons.person_outline_rounded,
                // ),
              ),
              // CircleAvatar(
              //   radius: 36,
              //   child: Text(
              //     controller.activeProfileName.substring(0, 1).toUpperCase(),
              //   ),
              // ),
              const SizedBox(height: 12),
              Text(
                controller.activeProfileName,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              Text(
                user.email,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 24),
              Card(
                child: Obx(
                  () => ListTile(
                    leading: const Icon(Icons.edit_outlined),
                    title: const Text('Change account name'),
                    subtitle: Text(user.name),
                    trailing: controller.isUpdatingName.value
                        ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: colors.primary,
                            ),
                          )
                        : const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                    onTap: controller.isUpdatingName.value
                        ? null
                        : controller.openEditNameSheet,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.badge_outlined),
                  title: const Text('Personal details'),
                  subtitle: Text(
                    _personalDetailsSummary(
                      activeProfile,
                    ),
                  ),
                  trailing:
                      const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                  onTap: controller.openPersonalDetailsPage,
                ),
              ),
              const SizedBox(height: 12),
              if (nutritionTargets != null) ...[
                _ProfileNutritionTargetsCard(targets: nutritionTargets),
                const SizedBox(height: 12),
              ],
              Card(
                child: ListTile(
                  leading: const Icon(Icons.swap_horiz_rounded),
                  title: const Text('Switch profile'),
                  subtitle: Text(
                    'Current: ${session.activeProfileName.value ?? user.name}',
                  ),
                  trailing:
                      const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                  onTap: controller.switchProfile,
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.family_restroom_outlined),
                  title: const Text('Manage sub profiles'),
                  subtitle:
                      Text('${user.profiles.length} profiles in this account'),
                  trailing:
                      const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                  onTap: controller.manageProfiles,
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.workspace_premium_outlined),
                  title: const Text('Membership & limits'),
                  subtitle: const Text(
                    'Manage plans, renewals, credits, and restores.',
                  ),
                  trailing:
                      const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                  onTap: controller.openSubscriptionPage,
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Obx(
                  () => ListTile(
                    leading: const Icon(Icons.picture_as_pdf_outlined),
                    title: const Text('Share health report'),
                    subtitle: const Text(
                      'A PDF of meals, steps, medicines, vitals, visits and '
                      'reports for a date range you choose.',
                    ),
                    trailing: controller.isExporting.value
                        ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: colors.primary,
                            ),
                          )
                        : const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                    onTap: controller.isExporting.value
                        ? null
                        : () => controller.shareProfilesAsPdf(context),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: SwitchListTile(
                  value: controller.isPublic.value,
                  onChanged: (value) => controller.togglePublic(value),
                  title: const Text('Public account'),
                  subtitle: const Text(
                    'When enabled, every profile in this account becomes public.',
                  ),
                  secondary: const Icon(Icons.public),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Profiles',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              ...user.profiles.map(
                (profile) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Container(
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: colors.outlineVariant),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      leading: CircleAvatar(
                        child: Text(profile.name.substring(0, 1).toUpperCase()),
                      ),
                      title: Text(profile.name),
                      subtitle: Text(profile.relationship),
                      trailing: session.activeProfileId.value == profile.id
                          ? Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: colors.primary,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                'Active',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(color: colors.onPrimary),
                              ),
                            )
                          : null,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.notifications_outlined),
                  title: const Text('Notifications'),
                  subtitle: const Text(
                    'Manage medicine, routine and meal plan reminders.',
                  ),
                  trailing: const Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 16,
                  ),
                  onTap: () => Get.to(() => const NotificationSettingsView()),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.star_border_rounded),
                  title: const Text('Rate ImHealthee'),
                  subtitle: const Text(
                    'Tell others what you think on the Play Store.',
                  ),
                  trailing: const Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 16,
                  ),
                  // Opens the store listing rather than asking Play for the
                  // in-app sheet: that request is rate-limited and often shows
                  // nothing, which from a button the user pressed would just
                  // look broken.
                  onTap: () => Get.find<AppReviewService>().openStoreListing(),
                ),
              ),
              // Dark mode toggle hidden. The theme itself still works — this
              // only removes the manual switch — so uncommenting brings it
              // back exactly as it was.
              // const SizedBox(height: 12),
              // Card(
              //   child: Obx(
              //     () => SwitchListTile(
              //       value: controller.themeService.isDarkMode,
              //       onChanged: controller.toggleTheme,
              //       title: const Text('Dark mode'),
              //       subtitle: Text(
              //         controller.themeService.isDarkMode
              //             ? 'Using the dark theme.'
              //             : 'Using the light theme.',
              //       ),
              //       secondary: Icon(
              //         controller.themeService.isDarkMode
              //             ? Icons.dark_mode_outlined
              //             : Icons.light_mode_outlined,
              //       ),
              //     ),
              //   ),
              // ),
              // Debug builds only. Switching this on makes the app open into a
              // mock-data gallery on *every* launch, so a curious user in
              // production would effectively lose access to their own app and
              // have no idea why.
              if (!kReleaseMode) ...[
                const SizedBox(height: 12),
                Card(
                  child: Obx(
                    () => SwitchListTile(
                      value: controller.developerGalleryService.enabled.value,
                      onChanged: controller.toggleDeveloperGallery,
                      title: const Text('Developer Gallery'),
                      subtitle: const Text(
                        'Open straight into a screenshot gallery of every '
                        'core screen with mock data, on every launch.',
                      ),
                      secondary: const Icon(Icons.photo_camera_outlined),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Card(
                child: Obx(
                  () => ListTile(
                    leading: Icon(
                      Icons.delete_outline_rounded,
                      color: colors.error,
                    ),
                    title: Text(
                      'Delete account',
                      style: TextStyle(color: colors.error),
                    ),
                    trailing: controller.isDeletingAccount.value
                        ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: colors.error,
                            ),
                          )
                        : Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 16,
                            color: colors.error,
                          ),
                    onTap: controller.isDeletingAccount.value
                        ? null
                        : controller.confirmDeleteAccount,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.logout),
                  title: const Text('Log out'),
                  trailing: controller.isLoggingOut.value
                      ? const ButtonLoadingIndicator(
                          color: Color(0xFF3D5308),
                        )
                      : null,
                  onTap: controller.isLoggingOut.value
                      ? null
                      : controller.confirmLogout,
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

class _ProfileNutritionTargetsCard extends StatelessWidget {
  const _ProfileNutritionTargetsCard({required this.targets});

  final NutritionTargetsModel targets;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.monitor_heart_outlined, color: colors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Daily nutrition targets',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _TargetChip(label: 'Age', value: '${targets.age}'),
                _TargetChip(
                  label: 'Calories',
                  value: '${targets.caloriesKcal} kcal',
                ),
                _TargetChip(
                  label: 'Protein',
                  value: '${targets.proteinGrams} g',
                ),
                _TargetChip(label: 'Carbs', value: '${targets.carbsGrams} g'),
                _TargetChip(label: 'Fat', value: '${targets.fatGrams} g'),
                _TargetChip(label: 'Water', value: targets.waterLabel),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TargetChip extends StatelessWidget {
  const _TargetChip({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}

String _personalDetailsSummary(AccountProfileModel profile) {
  final country = profile.country?.trim();
  final gender = profile.gender?.trim();
  final dob = profile.dateOfBirth;
  final heightCm = profile.heightCm;
  final unit = profile.heightDisplayUnit;

  final pieces = <String>[];
  if (heightCm != null) {
    if (unit == 'ft') {
      final totalInches = (heightCm / 2.54).round();
      final feet = totalInches ~/ 12;
      final inches = totalInches % 12;
      pieces.add('$feet\'$inches"');
    } else {
      pieces.add('${heightCm.round()} cm');
    }
  }
  if (dob != null) {
    pieces.add('${dob.day}/${dob.month}/${dob.year}');
  }
  if (country != null && country.isNotEmpty) {
    pieces.add(country);
  }
  if (gender != null && gender.isNotEmpty) {
    pieces.add(gender);
  }

  if (pieces.isEmpty) {
    return 'No personal details saved yet.';
  }
  return pieces.join(' · ');
}
