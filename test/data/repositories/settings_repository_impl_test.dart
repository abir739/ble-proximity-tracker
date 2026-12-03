import 'package:ble_tracker/data/repositories/settings_repository_impl.dart';
import 'package:ble_tracker/domain/entities/alert_settings.dart';
import 'package:ble_tracker/domain/entities/finder_feedback_settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('SettingsRepositoryImpl', () {
    test('loadSettings returns defaults when nothing has been saved', () async {
      SharedPreferences.setMockInitialValues({});
      final repo = SettingsRepositoryImpl(
        await SharedPreferences.getInstance(),
      );

      final settings = repo.loadSettings();

      expect(settings.thresholdMeters, AlertSettings.defaults.thresholdMeters);
      expect(settings.sustainDuration, AlertSettings.defaults.sustainDuration);
    });

    test(
      'saveThreshold and saveSustainDuration persist and round-trip',
      () async {
        SharedPreferences.setMockInitialValues({});
        final repo = SettingsRepositoryImpl(
          await SharedPreferences.getInstance(),
        );

        await repo.saveThreshold(7.5);
        await repo.saveSustainDuration(const Duration(seconds: 20));

        final settings = repo.loadSettings();
        expect(settings.thresholdMeters, 7.5);
        expect(settings.sustainDuration, const Duration(seconds: 20));
      },
    );

    test('finder feedback defaults to vibrate on, sound off', () async {
      SharedPreferences.setMockInitialValues({});
      final repo = SettingsRepositoryImpl(
        await SharedPreferences.getInstance(),
      );

      expect(repo.loadFinderFeedback(), FinderFeedbackSettings.defaults);
      expect(repo.loadFinderFeedback().vibrate, isTrue);
      expect(repo.loadFinderFeedback().sound, isFalse);
    });

    test('saveFinderFeedback persists and round-trips', () async {
      SharedPreferences.setMockInitialValues({});
      final repo = SettingsRepositoryImpl(
        await SharedPreferences.getInstance(),
      );

      await repo.saveFinderFeedback(
        const FinderFeedbackSettings(vibrate: false, sound: true),
      );

      expect(
        repo.loadFinderFeedback(),
        const FinderFeedbackSettings(vibrate: false, sound: true),
      );
    });
  });
}
