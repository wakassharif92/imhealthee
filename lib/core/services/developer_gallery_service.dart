import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Dev-only "screenshot mode" for capturing App Store / Play Store store
/// listing images. When enabled, the app opens straight into the Developer
/// Gallery on every launch, showing every core feature screen populated
/// with realistic mock data instead of real account data.
class DeveloperGalleryService extends GetxService {
  DeveloperGalleryService(this._prefs) {
    // Never on in a release build. The toggle is hidden there, so a device
    // that had it switched on in an earlier build would otherwise open into
    // the mock gallery on every launch with no way back to the real app.
    // The stored value is cleared too, so it cannot resurface later.
    if (kReleaseMode) {
      enabled.value = false;
      if (_prefs.getBool(_enabledKey) == true) {
        _prefs.setBool(_enabledKey, false);
      }
      return;
    }
    enabled.value = _prefs.getBool(_enabledKey) ?? false;
  }

  final SharedPreferences _prefs;

  // Bumped from v1 to v2 to force every device back to "off" regardless of
  // what an earlier build (which defaulted to on) had already saved locally
  // — a stored value always wins over a code default, so changing the
  // default alone didn't reach devices that already had v1 set to true.
  static const _enabledKey = 'developer_gallery_enabled_v2';

  final enabled = false.obs;

  /// True only while the user is actually browsing gallery-opened screens
  /// (never persisted). Every controller's real data-fetch checks this and
  /// skips itself, so a background Supabase call can't race in and
  /// overwrite the mock data just after it's set. Reset to false by
  /// "Use app" so real screens fetch normally again.
  final isPreviewing = false.obs;

  Future<void> setEnabled(bool value) async {
    enabled.value = value;
    await _prefs.setBool(_enabledKey, value);
  }
}
