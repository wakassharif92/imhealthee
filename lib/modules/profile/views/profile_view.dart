import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/services/session_service.dart';
import '../../../core/widgets/app_loader.dart';
import '../../../data/models/account_profile_model.dart';
import '../controllers/profile_controller.dart';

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
                      controller.activeProfile ?? user.profiles.first,
                    ),
                  ),
                  trailing:
                      const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                  onTap: controller.openPersonalDetailsPage,
                ),
              ),
              const SizedBox(height: 12),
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
                    title: const Text('Share profile as PDF'),
                    subtitle: const Text(
                      'Select profiles and date range for logs and steps.',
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
                child: Obx(
                  () => SwitchListTile(
                    value: controller.themeService.isDarkMode,
                    onChanged: controller.toggleTheme,
                    title: const Text('Dark mode'),
                    subtitle: Text(
                      controller.themeService.isDarkMode
                          ? 'Using the dark theme.'
                          : 'Using the light theme.',
                    ),
                    secondary: Icon(
                      controller.themeService.isDarkMode
                          ? Icons.dark_mode_outlined
                          : Icons.light_mode_outlined,
                    ),
                  ),
                ),
              ),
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
                  onTap: controller.confirmLogout,
                ),
              ),
            ],
          );
        }),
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
