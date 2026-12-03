package com.abir.ble_tracker.channels

import com.abir.ble_tracker.feedback.FeedbackManager
import io.flutter.plugin.common.MethodChannel

// Separate from BleMethodChannel on purpose: beeps and vibration aren't
// Bluetooth, so they get their own small channel instead of growing the BLE one.
class FeedbackMethodChannel(
    channel: MethodChannel,
    private val feedbackManager: FeedbackManager,
) {

    init {
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "beep" -> {
                    feedbackManager.beep(call.argument<Int>("durationMs") ?: 80)
                    result.success(null)
                }
                "vibrate" -> {
                    // Dart ints arrive as Int or Long depending on size, so
                    // read as Number and convert.
                    val ms = call.argument<Number>("durationMs")?.toLong() ?: 40L
                    feedbackManager.vibrate(ms)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }
}
