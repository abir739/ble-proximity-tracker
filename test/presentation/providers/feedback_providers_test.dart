import 'package:ble_tracker/presentation/providers/feedback_providers.dart';
import 'package:ble_tracker/presentation/providers/settings_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  // A fresh container over the same SharedPreferences = an app restart.
  Future<ProviderContainer> startApp() async {
    final prefs = await SharedPreferences.getInstance();
    return ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
  }

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('toggles flip the state', () async {
    final container = await startApp();
    addTearDown(container.dispose);
    final notifier = container.read(finderFeedbackProvider.notifier);

    notifier.toggleSound();
    notifier.toggleVibrate();

    final settings = container.read(finderFeedbackProvider);
    expect(settings.sound, isTrue);
    expect(settings.vibrate, isFalse);
  });

  test('choices survive an app restart', () async {
    final first = await startApp();
    first.read(finderFeedbackProvider.notifier)
      ..toggleSound()
      ..toggleVibrate();
    // Let the async SharedPreferences writes finish.
    await Future<void>.delayed(Duration.zero);
    first.dispose();

    final second = await startApp();
    addTearDown(second.dispose);
    final settings = second.read(finderFeedbackProvider);
    expect(settings.sound, isTrue);
    expect(settings.vibrate, isFalse);
  });
}
