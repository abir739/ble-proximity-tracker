import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/repositories/settings_repository_impl.dart';
import '../../domain/entities/alert_settings.dart';
import '../../domain/repositories/settings_repository.dart';

// Overridden in main() with a preloaded instance before runApp() — reading
// SharedPreferences itself doesn't need an Activity, unlike the notification
// plugin, so awaiting it before runApp() is safe.
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('sharedPreferencesProvider must be overridden');
});

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepositoryImpl(ref.watch(sharedPreferencesProvider));
});

class AlertSettingsNotifier extends Notifier<AlertSettings> {
  @override
  AlertSettings build() {
    return ref.watch(settingsRepositoryProvider).loadSettings();
  }

  void updateThreshold(double meters) {
    ref.read(settingsRepositoryProvider).saveThreshold(meters);
    state = state.copyWith(thresholdMeters: meters);
  }

  void updateSustainDuration(Duration duration) {
    ref.read(settingsRepositoryProvider).saveSustainDuration(duration);
    state = state.copyWith(sustainDuration: duration);
  }
}

final alertSettingsProvider =
    NotifierProvider<AlertSettingsNotifier, AlertSettings>(
  AlertSettingsNotifier.new,
);
