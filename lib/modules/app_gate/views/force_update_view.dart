import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/app_config.dart';
import '../../../core/services/remote_config_service.dart';
import '../../../core/widgets/app_gradient_background.dart';

/// Full-screen, non-dismissible blocker shown when the installed app
/// version is below the server-required minimum for this platform and a
/// force-update flag is set. There is deliberately no way to bypass this.
class ForceUpdateView extends StatelessWidget {
  const ForceUpdateView({super.key});

  String get _storeUrl =>
      Platform.isIOS ? AppConfig.iosAppStoreUrl : AppConfig.androidPlayStoreUrl;

  Future<void> _openStore() async {
    if (_storeUrl.isEmpty) return;
    final opened = await launchUrl(
      Uri.parse(_storeUrl),
      mode: LaunchMode.externalApplication,
    );
    if (!opened) {
      Get.snackbar('Update', 'Could not open the store right now.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final remoteConfig = Get.find<RemoteConfigService>();
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AppGradientBackground(
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      color: colors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.system_update_alt_rounded,
                      color: colors.onPrimary,
                      size: 44,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Obx(
                    () => Text(
                      remoteConfig.updateTitle.value,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: colors.onSurface,
                          ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Obx(
                    () => Text(
                      remoteConfig.updateMessage.value,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            color: colors.onSurface.withValues(alpha: 0.75),
                            height: 1.45,
                          ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _storeUrl.isEmpty ? null : _openStore,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(54),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      child: const Text(
                        'Update now',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
