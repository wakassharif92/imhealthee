import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/app_config.dart';

class HydrationEnvironmentService extends GetxService {
  HydrationEnvironmentService(this._prefs) {
    _restoreTodayAdjustment();
  }

  static const _adjustmentDateKey = 'hydration_weather_adjustment_date_v1';
  static const _attemptDateKey = 'hydration_weather_attempt_date_v1';
  static const _adjustmentValueKey = 'hydration_weather_adjustment_value_v1';
  static const _summaryKey = 'hydration_weather_summary_v1';
  static const _attributionKey = 'hydration_weather_attribution_v1';
  static const _sourceKey = 'hydration_weather_source_v1';

  final SharedPreferences _prefs;
  final locationClimateAdjustmentMlPerKg = RxnDouble();
  final isCheckingLocation = false.obs;
  final weatherSummary = ''.obs;
  final weatherAttribution = ''.obs;
  final hydrationAdjustmentSource = ''.obs;

  bool get hasLocationClimateAdjustment =>
      locationClimateAdjustmentMlPerKg.value != null;

  double get waterAdjustmentMlPerKg =>
      locationClimateAdjustmentMlPerKg.value ?? 0;

  bool get hasAttemptedToday => _prefs.getString(_attemptDateKey) == _todayKey;

  /// True only when today's cached adjustment came from a real live-weather
  /// call, not the local climate fallback. A fallback result should keep
  /// retrying on subsequent logs instead of being stuck for the whole day.
  bool get hasLiveWeatherToday =>
      hasAttemptedToday && hydrationAdjustmentSource.value == 'weather';

  Future<double?> requestTodayWeatherAdjustmentIfNeeded() async {
    _restoreTodayAdjustment();
    if (hasLiveWeatherToday) {
      return locationClimateAdjustmentMlPerKg.value;
    }
    return requestLocationClimateAdjustment();
  }

  Future<double?> requestLocationClimateAdjustment() async {
    if (isCheckingLocation.value) {
      return locationClimateAdjustmentMlPerKg.value;
    }

    isCheckingLocation.value = true;
    try {
      await _prefs.setString(_attemptDateKey, _todayKey);
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw Exception(
            'Please enable location services to adjust water target.');
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        throw Exception('Location permission was not allowed.');
      }
      if (permission == LocationPermission.deniedForever) {
        throw Exception(
          'Location permission is blocked. Enable it from app settings to use local climate for water target.',
        );
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          // Without a limit this waits indefinitely for a fix. A cold GPS
          // start on a fresh install can take minutes, and a water-target
          // refinement is never worth that — give up and try again later.
          timeLimit: Duration(seconds: 15),
        ),
      );
      final adjustment = estimateClimateWaterAdjustment(
        latitude: position.latitude,
      );
      final weatherAdjustment = await _fetchWeatherAdjustment(
        latitude: position.latitude,
        longitude: position.longitude,
        fallbackAdjustment: adjustment,
      );
      locationClimateAdjustmentMlPerKg.value = weatherAdjustment;
      await _saveTodayAdjustment(weatherAdjustment);
      return weatherAdjustment;
    } finally {
      isCheckingLocation.value = false;
    }
  }

  void clearLocationClimateAdjustment() {
    locationClimateAdjustmentMlPerKg.value = null;
    weatherSummary.value = '';
    weatherAttribution.value = '';
    hydrationAdjustmentSource.value = '';
  }

  void _restoreTodayAdjustment() {
    if (_prefs.getString(_adjustmentDateKey) != _todayKey) {
      locationClimateAdjustmentMlPerKg.value = null;
      weatherSummary.value = '';
      weatherAttribution.value = '';
      hydrationAdjustmentSource.value = '';
      return;
    }

    final value = _prefs.getDouble(_adjustmentValueKey);
    if (value == null) {
      return;
    }
    locationClimateAdjustmentMlPerKg.value = value;
    weatherSummary.value = _prefs.getString(_summaryKey) ?? '';
    weatherAttribution.value = _prefs.getString(_attributionKey) ?? '';
    hydrationAdjustmentSource.value = _prefs.getString(_sourceKey) ?? '';
  }

  Future<void> _saveTodayAdjustment(double adjustment) async {
    await _prefs.setString(_adjustmentDateKey, _todayKey);
    await _prefs.setDouble(_adjustmentValueKey, adjustment);
    await _prefs.setString(_summaryKey, weatherSummary.value);
    await _prefs.setString(_attributionKey, weatherAttribution.value);
    await _prefs.setString(_sourceKey, hydrationAdjustmentSource.value);
  }

  String get _todayKey {
    final now = DateTime.now();
    return '${now.year.toString().padLeft(4, '0')}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
  }

  Future<double> _fetchWeatherAdjustment({
    required double latitude,
    required double longitude,
    required double fallbackAdjustment,
  }) async {
    try {
      final response = await Supabase.instance.client.functions.invoke(
        AppConfig.hydrationWeatherFunctionName,
        body: {
          'latitude': latitude,
          'longitude': longitude,
        },
      ).timeout(const Duration(seconds: 12));

      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw Exception('Weather response was invalid.');
      }
      final error = data['error'];
      if (error is String && error.trim().isNotEmpty) {
        throw Exception(error);
      }

      final adjustment = (data['adjustment_ml_per_kg'] as num?)?.toDouble() ??
          fallbackAdjustment;
      final tempC = (data['temp_c'] as num?)?.toDouble();
      final feelsLikeC = (data['feelslike_c'] as num?)?.toDouble();
      final humidity = (data['humidity'] as num?)?.toInt();
      final condition = '${data['condition'] ?? ''}'.trim();
      final locationName = '${data['location_name'] ?? ''}'.trim();

      weatherSummary.value = _weatherSummary(
        tempC: tempC,
        feelsLikeC: feelsLikeC,
        humidity: humidity,
        condition: condition,
        locationName: locationName,
      );
      weatherAttribution.value =
          '${data['attribution'] ?? 'Weather data by WeatherAPI.com'}';
      hydrationAdjustmentSource.value = 'weather';
      return adjustment;
    } catch (_) {
      weatherSummary.value =
          'Using local climate estimate because live weather is unavailable.';
      weatherAttribution.value = '';
      hydrationAdjustmentSource.value = 'climate';
      return fallbackAdjustment;
    }
  }

  String _weatherSummary({
    required double? tempC,
    required double? feelsLikeC,
    required int? humidity,
    required String condition,
    required String locationName,
  }) {
    final pieces = <String>[];
    if (locationName.isNotEmpty) {
      pieces.add(locationName);
    }
    if (feelsLikeC != null) {
      pieces.add('feels like ${feelsLikeC.round()}°C');
    } else if (tempC != null) {
      pieces.add('${tempC.round()}°C');
    }
    if (humidity != null) {
      pieces.add('$humidity% humidity');
    }
    if (condition.isNotEmpty) {
      pieces.add(condition);
    }
    if (pieces.isEmpty) {
      return 'Water target uses live local weather.';
    }
    return 'Water target uses live weather: ${pieces.join(' · ')}.';
  }

  static double estimateClimateWaterAdjustment({
    required double latitude,
  }) {
    final absLatitude = latitude.abs();
    if (absLatitude <= 23.5) {
      return 5;
    }
    if (absLatitude <= 35) {
      return 2.5;
    }
    return 0;
  }
}
