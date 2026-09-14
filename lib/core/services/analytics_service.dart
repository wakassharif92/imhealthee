import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:get/get.dart';

/// Product analytics, used to find where people stop using the app.
///
/// Two rules govern everything here, and both matter more than any single
/// event:
///
/// 1. **No health content ever leaves the device through this.** Event names
///    and small enums only — `food_logged` with `method: photo`, never the
///    name of the food, the medicine, the vital reading, or what someone
///    wrote about how they feel. Sending that to a third party would need to
///    be declared in Play's Data Safety form and the privacy policy, and is
///    exactly the kind of thing that gets a health app pulled.
/// 2. **Analytics must never break the app.** Every call is fire-and-forget
///    and swallows its errors. A missing Firebase config, no network, or a
///    failed init leaves the app working normally with analytics simply off.
class AnalyticsService extends GetxService {
  FirebaseAnalytics? _analytics;
  bool _enabled = false;

  bool get isEnabled => _enabled;

  /// Set once Firebase has initialised. Kept separate from the constructor so
  /// a failed Firebase init just leaves this service inert instead of taking
  /// the app down at startup.
  void attach(FirebaseAnalytics analytics) {
    _analytics = analytics;
    _enabled = true;
  }

  FirebaseAnalyticsObserver? get observer {
    final analytics = _analytics;
    if (analytics == null) return null;
    return FirebaseAnalyticsObserver(analytics: analytics);
  }

  Future<void> _log(String name, [Map<String, Object>? params]) async {
    final analytics = _analytics;
    if (analytics == null) return;
    try {
      await analytics.logEvent(name: name, parameters: params);
    } catch (_) {
      // Never surface an analytics failure to the user.
    }
  }

  /// Screens reached by a route change are captured automatically by
  /// [observer]. This exists for the ones that are not: the app shell swaps
  /// its main tabs inside an IndexedStack, so moving between Home, Social,
  /// Steps and Profile never changes the route and would otherwise be
  /// invisible — making it look as though everyone stays on Home.
  Future<void> logScreen(String screenName) async {
    final analytics = _analytics;
    if (analytics == null) return;
    try {
      await analytics.logScreenView(screenName: screenName);
    } catch (_) {}
  }

  /// Durable attributes used to segment every report — for example, whether
  /// paid users drop off at the same place free users do.
  Future<void> setUserProperty(String name, String? value) async {
    final analytics = _analytics;
    if (analytics == null) return;
    try {
      await analytics.setUserProperty(name: name, value: value);
    } catch (_) {}
  }

  /// Ties events to the signed-in account so funnels can follow one person
  /// across sessions and devices. This is an opaque id, not an email or name.
  Future<void> setUserId(String? userId) async {
    final analytics = _analytics;
    if (analytics == null) return;
    try {
      await analytics.setUserId(id: userId);
    } catch (_) {}
  }

  // ---------------------------------------------------------------------
  // Activation — the funnel that usually leaks worst, and the one that says
  // whether ad spend is turning into actual users.
  // ---------------------------------------------------------------------

  Future<void> signUpCompleted(String method) =>
      _log('sign_up_completed', {'method': method});

  Future<void> loginCompleted(String method) =>
      _log('login_completed', {'method': method});

  Future<void> profileCreated(int profileCount) =>
      _log('profile_created', {'profile_count': profileCount});

  Future<void> aiConsentGranted() => _log('ai_consent_granted');

  Future<void> notificationPermission(bool granted) =>
      _log('notification_permission', {'granted': granted ? 1 : 0});

  // ---------------------------------------------------------------------
  // Core value — is anyone actually recording anything?
  // ---------------------------------------------------------------------

  /// [method]: text | photo | quick_check
  Future<void> foodLogged(String method) =>
      _log('food_logged', {'method': method});

  Future<void> drinkLogged() => _log('drink_logged');

  /// [type]: scheduled | as_needed
  Future<void> medicineAdded(String type) =>
      _log('medicine_added', {'type': type});

  Future<void> vitalLogged() => _log('vital_logged');

  Future<void> emotionCheckInSaved() => _log('emotion_check_in_saved');

  // ---------------------------------------------------------------------
  // AI features — which ones are worth their cost.
  // ---------------------------------------------------------------------

  Future<void> aiRequested(String feature, int cost) =>
      _log('ai_requested', {'feature': feature, 'credit_cost': cost});

  Future<void> aiCompleted(String feature) =>
      _log('ai_completed', {'feature': feature});

  Future<void> aiFailed(String feature, String reason) =>
      _log('ai_failed', {'feature': feature, 'reason': reason});

  // Quick Check gets its own three-step funnel because it is new and its
  // whole premise — that a look-only feature converts into logging — is
  // unproven.
  Future<void> quickCheckStarted() => _log('quick_check_started');

  Future<void> quickCheckResultShown() => _log('quick_check_result_shown');

  Future<void> quickCheckRecalculated() => _log('quick_check_recalculated');

  Future<void> quickCheckAddedToLog() => _log('quick_check_added_to_log');

  Future<void> quickCheckAbandoned() => _log('quick_check_abandoned');

  // ---------------------------------------------------------------------
  // Money — where the ad spend either pays back or does not.
  // ---------------------------------------------------------------------

  Future<void> paywallViewed(String source) =>
      _log('paywall_viewed', {'source': source});

  /// Fired at the moment a limit actually blocks someone. This is the single
  /// most useful signal for pricing: it names which feature people run out
  /// on, rather than leaving it to guesswork.
  Future<void> outOfCredits(String feature) =>
      _log('out_of_credits', {'feature': feature});

  Future<void> subscriptionStarted(String plan) =>
      _log('subscription_started', {'plan': plan});
}
