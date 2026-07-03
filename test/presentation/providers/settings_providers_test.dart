import 'package:ble_tracker/domain/entities/alert_settings.dart';
import 'package:ble_tracker/presentation/providers/settings_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late ProviderContainer container;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
  });

  tearDown(() => container.dispose());

  test('starts with default settings', () {
    final settings = container.read(alertSettingsProvider);
    expect(settings.thresholdMeters, AlertSettings.defaults.thresholdMeters);
    expect(settings.sustainDuration, AlertSettings.defaults.sustainDuration);
  });

  test('updateThreshold updates state and persists', () {
    container.read(alertSettingsProvider.notifier).updateThreshold(8.0);

    expect(container.read(alertSettingsProvider).thresholdMeters, 8.0);

    final prefs = container.read(sharedPreferencesProvider);
    expect(prefs.getDouble('alert_threshold_meters'), 8.0);
  });

  test('updateSustainDuration updates state and persists', () {
    container
        .read(alertSettingsProvider.notifier)
        .updateSustainDuration(const Duration(seconds: 15));

    expect(
      container.read(alertSettingsProvider).sustainDuration,
      const Duration(seconds: 15),
    );

    final prefs = container.read(sharedPreferencesProvider);
    expect(prefs.getInt('alert_sustain_seconds'), 15);
  });
}
