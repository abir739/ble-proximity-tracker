import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/services/feedback_service.dart';

final feedbackServiceProvider = Provider<FeedbackService>((ref) {
  return FeedbackService();
});

class FinderFeedbackSettings {
  const FinderFeedbackSettings({this.vibrate = true, this.sound = false});

  final bool vibrate;
  final bool sound;

  bool get isAnyOn => vibrate || sound;
}

// Kept in memory for now: the toggles reset when the app restarts.
class FinderFeedbackNotifier extends Notifier<FinderFeedbackSettings> {
  @override
  FinderFeedbackSettings build() => const FinderFeedbackSettings();

  void toggleVibrate() => state =
      FinderFeedbackSettings(vibrate: !state.vibrate, sound: state.sound);

  void toggleSound() => state =
      FinderFeedbackSettings(vibrate: state.vibrate, sound: !state.sound);
}

final finderFeedbackProvider =
    NotifierProvider<FinderFeedbackNotifier, FinderFeedbackSettings>(
  FinderFeedbackNotifier.new,
);
