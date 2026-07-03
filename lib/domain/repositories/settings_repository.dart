import '../entities/alert_settings.dart';

abstract class SettingsRepository {
  AlertSettings loadSettings();

  Future<void> saveThreshold(double meters);

  Future<void> saveSustainDuration(Duration duration);
}
