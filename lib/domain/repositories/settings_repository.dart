import '../entities/alert_settings.dart';
import '../entities/finder_feedback_settings.dart';

abstract class SettingsRepository {
  AlertSettings loadSettings();

  Future<void> saveThreshold(double meters);

  Future<void> saveSustainDuration(Duration duration);

  FinderFeedbackSettings loadFinderFeedback();

  Future<void> saveFinderFeedback(FinderFeedbackSettings settings);
}
