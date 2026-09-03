import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_gradient_background.dart';
import '../../../core/widgets/app_loader.dart';
import '../controllers/profile_picker_controller.dart';

class ProfilePickerView extends GetView<ProfilePickerController> {
  const ProfilePickerView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AppGradientBackground(
        child: SafeArea(
          child: Obx(() {
            if (controller.isLoading.value && controller.user.value == null) {
              return const AppLoader();
            }

            final user = controller.user.value;
            if (user == null) return const SizedBox.shrink();

            return ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Text(
                  'Choose profile',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  'Account: ${user.name}',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 24),
                ...user.profiles.map(
                  (profile) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          child:
                              Text(profile.name.substring(0, 1).toUpperCase()),
                        ),
                        title: Text(profile.name),
                        subtitle: Text(profile.relationship),
                        trailing: const Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 16,
                        ),
                        onTap: () => controller.selectProfile(profile),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: controller.openAddProfileSheet,
                  icon: const Icon(Icons.person_add_alt_1_outlined),
                  label: const Text('Add sub profile'),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: controller.isLoggingOut.value
                      ? null
                      : controller.confirmLogout,
                  child: SizedBox(
                    width: 58,
                    height: 22,
                    child: Center(
                      child: controller.isLoggingOut.value
                          ? const ButtonLoadingIndicator(
                              color: Color(0xFF3D5308),
                            )
                          : const Text('Log out'),
                    ),
                  ),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}
