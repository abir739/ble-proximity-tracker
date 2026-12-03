import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/alert_settings.dart';
import '../../domain/entities/finder_feedback_settings.dart';
import '../../domain/repositories/settings_repository.dart';

class SettingsRepositoryImpl implements SettingsRepository {
  SettingsRepositoryImpl(this._prefs);

  static const _thresholdKey = 'alert_threshold_meters';
  static const _sustainSecondsKey = 'alert_sustain_seconds';
  static const _finderVibrateKey = 'finder_vibrate';
  static const _finderSoundKey = 'finder_sound';

  final SharedPreferences _prefs;

  @override
  AlertSettings loadSettings() {
    final threshold =
        _prefs.getDouble(_thresholdKey) ??
        AlertSettings.defaults.thresholdMeters;
    final sustainSeconds =
        _prefs.getInt(_sustainSecondsKey) ??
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

  @override
  FinderFeedbackSettings loadFinderFeedback() => FinderFeedbackSettings(
    vibrate:
        _prefs.getBool(_finderVibrateKey) ??
        FinderFeedbackSettings.defaults.vibrate,
    sound:
        _prefs.getBool(_finderSoundKey) ??
        FinderFeedbackSettings.defaults.sound,
  );

  @override
  Future<void> saveFinderFeedback(FinderFeedbackSettings settings) async {
    await _prefs.setBool(_finderVibrateKey, settings.vibrate);
    await _prefs.setBool(_finderSoundKey, settings.sound);
  }
}
