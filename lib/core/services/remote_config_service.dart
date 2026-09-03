import 'dart:io';

import 'package:get/get.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/models/remote_app_config_model.dart';
import '../config/app_config.dart';

/// Server-driven app gates: maintenance mode, forced updates, and a
/// dismissible home-screen announcement. Loaded once at startup — a
/// failure here (offline, table missing, etc.) always fails open so a
/// remote-config hiccup never blocks the app from launching normally.
class RemoteConfigService extends GetxService {
  final maintenanceMode = false.obs;
  final maintenanceTitle = ''.obs;
  final maintenanceMessage = ''.obs;
  final maintenanceUntil = Rxn<DateTime>();

  final forceUpdateRequired = false.obs;
  final updateTitle = ''.obs;
  final updateMessage = ''.obs;

  final isAnnouncementEnabled = false.obs;
  final announcementTitle = ''.obs;
  final announcementMessage = ''.obs;

  /// Display-only promotional pricing — never changes what the store
  /// actually charges (that's fixed by the base plan price in Play
  /// Console / App Store Connect). Just controls whether the subscription
  /// screens show a crossed-out "original price" next to the real price.
  final isOfferActive = false.obs;
  final offerMonthlyOriginalPrice = ''.obs;
  final offerYearlyOriginalPrice = ''.obs;
  final offerBadgeLabel = ''.obs;

  Future<void> load() async {
    if (!AppConfig.hasSupabaseConfig) return;
    try {
      final response = await Supabase.instance.client
          .from(AppConfig.remoteConfigTable)
          .select()
          .order('id')
          .limit(1)
          .maybeSingle();
      if (response == null) return;

      final config = RemoteAppConfigModel.fromJson(response);
      maintenanceMode.value = config.maintenanceMode;
      maintenanceTitle.value = config.title ?? 'Under maintenance';
      maintenanceMessage.value = config.message ??
          "We're making some improvements. Please check back shortly.";
      maintenanceUntil.value = config.maintenanceUntil;

      isAnnouncementEnabled.value = config.isAnnouncement;
      announcementTitle.value = config.title ?? '';
      announcementMessage.value = config.announcementMessage ?? '';

      isOfferActive.value = config.isOfferActive;
      offerMonthlyOriginalPrice.value = config.offerMonthlyOriginalPrice ?? '';
      offerYearlyOriginalPrice.value = config.offerYearlyOriginalPrice ?? '';
      offerBadgeLabel.value = config.offerBadgeLabel ?? 'LIMITED OFFER';

      await _evaluateForceUpdate(config);
    } catch (_) {
      // Fail open — never block app launch on a remote-config error.
    }
  }

  Future<void> _evaluateForceUpdate(RemoteAppConfigModel config) async {
    final requiredVersion =
        Platform.isIOS ? config.appVersionIos : config.appVersionAndroid;
    final forceFlag =
        Platform.isIOS ? config.forceUpdateIos : config.forceUpdateAndroid;
    if (forceFlag != true || requiredVersion == null || requiredVersion.isEmpty) {
      return;
    }

    final packageInfo = await PackageInfo.fromPlatform();
    if (_isVersionLower(packageInfo.version, requiredVersion)) {
      forceUpdateRequired.value = true;
      updateTitle.value = config.title ?? 'Update required';
      updateMessage.value = config.message ??
          'A new version of the app is available. Please update to continue.';
    }
  }

  bool _isVersionLower(String current, String required) {
    final currentParts = current.split('.').map(_toInt).toList();
    final requiredParts = required.split('.').map(_toInt).toList();
    final length = requiredParts.length > currentParts.length
        ? requiredParts.length
        : currentParts.length;
    for (var i = 0; i < length; i++) {
      final currentValue = i < currentParts.length ? currentParts[i] : 0;
      final requiredValue = i < requiredParts.length ? requiredParts[i] : 0;
      if (currentValue != requiredValue) {
        return currentValue < requiredValue;
      }
    }
    return false;
  }

  int _toInt(String value) => int.tryParse(value.trim()) ?? 0;
}
