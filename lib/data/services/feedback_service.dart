import 'package:flutter/services.dart';

import '../../core/platform_channel/ble_channel.dart';

// Beeps and vibration for the finder, implemented natively (FeedbackManager.kt).
// Feedback is a nice-to-have: a platform error here must never break finding,
// so failures are swallowed.
class FeedbackService {
  static const _channel = MethodChannel(BleChannel.feedbackName);

  Future<void> beep({int durationMs = 80}) =>
      _invoke('beep', {'durationMs': durationMs});

  Future<void> vibrate({int durationMs = 40}) =>
      _invoke('vibrate', {'durationMs': durationMs});

  Future<void> _invoke(String method, Map<String, Object> args) async {
    try {
      await _channel.invokeMethod<void>(method, args);
    } on PlatformException {
      // Ignored on purpose — see class comment.
    } on MissingPluginException {
      // No native side (e.g. widget tests) — nothing to do.
    }
  }
}
