import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/alert_settings.dart';
import '../../domain/repositories/settings_repository.dart';

class SettingsRepositoryImpl implements SettingsRepository {
  SettingsRepositoryImpl(this._prefs);

  static const _thresholdKey = 'alert_threshold_meters';
  static const _sustainSecondsKey = 'alert_sustain_seconds';

  final SharedPreferences _prefs;

  @override
  AlertSettings loadSettings() {
    final threshold = _prefs.getDouble(_thresholdKey) ??
        AlertSettings.defaults.thresholdMeters;
    final sustainSeconds = _prefs.getInt(_sustainSecondsKey) ??
        AlertSettings.defaults.sustainDuration.inSeconds;

    return AlertSettings(
      thresholdMeters: threshold,
      sustainDuration: Duration(seconds: sustainSeconds),
    );
  }

  @override
  Future<void> saveThreshold(double meters) {
    return _prefs.setDouble(_thresholdKey, meters);
  }

  @override
  Future<void> saveSustainDuration(Duration duration) {
    return _prefs.setInt(_sustainSecondsKey, duration.inSeconds);
  }
}
