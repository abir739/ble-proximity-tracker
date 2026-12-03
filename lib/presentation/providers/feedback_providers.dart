import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/services/feedback_service.dart';
import '../../domain/entities/finder_feedback_settings.dart';
import 'settings_providers.dart';

final feedbackServiceProvider = Provider<FeedbackService>((ref) {
  return FeedbackService();
});

// Loaded from and saved to SharedPreferences (via SettingsRepository), so the
// user's choice survives an app restart.
class FinderFeedbackNotifier extends Notifier<FinderFeedbackSettings> {
  @override
  FinderFeedbackSettings build() =>
      ref.watch(settingsRepositoryProvider).loadFinderFeedback();

  void toggleVibrate() => _update(state.copyWith(vibrate: !state.vibrate));

  void toggleSound() => _update(state.copyWith(sound: !state.sound));

  void _update(FinderFeedbackSettings next) {
    state = next;
    ref.read(settingsRepositoryProvider).saveFinderFeedback(next);
  }
}

final finderFeedbackProvider =
    NotifierProvider<FinderFeedbackNotifier, FinderFeedbackSettings>(
      FinderFeedbackNotifier.new,
    );
