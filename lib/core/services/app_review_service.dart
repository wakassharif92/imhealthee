import 'package:get/get.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Asks for a store review at a moment the user is likely to feel the app has
/// been worth their time.
///
/// Google's in-app review API has rules that are easy to get wrong, and the
/// behaviour here is shaped by them:
///
/// * **The dialog is not ours to show.** `requestReview()` is a request; Play
///   decides, applies its own quota (a small number of times per year per
///   user), and often shows nothing. There is no callback telling us whether
///   it appeared, so nothing in the app may depend on the outcome.
/// * **Never pre-prompt.** Asking "enjoying the app?" first, or only asking
///   users who seem happy, is against policy. We just ask Play at a sensible
///   moment and let it decide.
/// * **Never behind a button.** A "Rate us" button that silently does nothing
///   when the quota is spent looks broken — an explicit button must open the
///   store listing instead, which [openStoreListing] does.
/// * **It will not appear in a sideloaded build.** The app has to be
///   installed by Play, so this cannot be tested from a Loadly APK.
class AppReviewService extends GetxService {
  AppReviewService(this._prefs);

  final SharedPreferences _prefs;
  final _inAppReview = InAppReview.instance;

  static const _firstUseKey = 'review_first_use_at_v1';
  static const _lastRequestKey = 'review_last_request_at_v1';
  static const _actionCountKey = 'review_action_count_v1';

  /// Someone has to have used the app enough to have an opinion worth giving.
  static const _minActions = 12;
  static const _minDaysSinceFirstUse = 3;
  /// Play's own quota is stricter than this, but asking on our side too keeps
  /// us from burning a user's limited prompts on a weak moment.
  static const _minDaysBetweenRequests = 120;

  /// Counts something the user did that made the app useful — logging a meal,
  /// finishing an insight. Cheap, so it can be called freely.
  Future<void> recordMeaningfulAction() async {
    _prefs.setString(
      _firstUseKey,
      _prefs.getString(_firstUseKey) ?? DateTime.now().toIso8601String(),
    );
    await _prefs.setInt(
      _actionCountKey,
      (_prefs.getInt(_actionCountKey) ?? 0) + 1,
    );
  }

  /// Call at a point of completion — never mid-task and never on launch.
  /// Silently does nothing when the user has not earned the moment yet, when
  /// asked recently, or when the device cannot show it.
  Future<void> requestReviewIfEarned() async {
    try {
      if (!_isEligible()) return;
      if (!await _inAppReview.isAvailable()) return;

      // Recorded before the request, not after: Play may show nothing at all,
      // and retrying on every subsequent meal would spend the user's quota on
      // repeated attempts.
      await _prefs.setString(
        _lastRequestKey,
        DateTime.now().toIso8601String(),
      );
      await _inAppReview.requestReview();
    } catch (_) {
      // A review prompt is never worth interrupting the user for.
    }
  }

  bool _isEligible() {
    final actions = _prefs.getInt(_actionCountKey) ?? 0;
    if (actions < _minActions) return false;

    final firstUse = _dateFrom(_prefs.getString(_firstUseKey));
    if (firstUse == null ||
        DateTime.now().difference(firstUse).inDays < _minDaysSinceFirstUse) {
      return false;
    }

    final lastRequest = _dateFrom(_prefs.getString(_lastRequestKey));
    if (lastRequest != null &&
        DateTime.now().difference(lastRequest).inDays <
            _minDaysBetweenRequests) {
      return false;
    }
    return true;
  }

  /// For an explicit "Rate this app" action. Opens the real store page rather
  /// than the in-app sheet, so the user always gets something.
  Future<void> openStoreListing() async {
    try {
      await _inAppReview.openStoreListing(appStoreId: _appStoreId);
    } catch (_) {}
  }

  /// Only used on iOS; Android resolves the listing from the package name.
  static const _appStoreId = '';

  DateTime? _dateFrom(String? value) {
    if (value == null) return null;
    return DateTime.tryParse(value);
  }
}
