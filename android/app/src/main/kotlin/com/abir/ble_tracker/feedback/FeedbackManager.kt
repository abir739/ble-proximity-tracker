package com.abir.ble_tracker.feedback

import android.content.Context
import android.media.AudioManager
import android.media.ToneGenerator
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.util.Log

// Short beeps and vibrations for the finder's "getting warmer" feedback.
// Uses built-in Android APIs only: ToneGenerator synthesises the beep, so the
// app ships no audio files and needs no extra packages.
class FeedbackManager(private val context: Context) {

    companion object {
        private const val TAG = "FeedbackManager"
        private const val BEEP_VOLUME = 80 // 0–100, relative to the stream volume
    }

    // Created on first use and kept: building a ToneGenerator per beep is
    // slow and can fail when the audio system runs out of tone slots.
    private var toneGenerator: ToneGenerator? = null

    private val vibrator: Vibrator? by lazy {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val manager = context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
            manager?.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            context.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
        }
    }

    fun beep(durationMs: Int) {
        try {
            val generator = toneGenerator
                ?: ToneGenerator(AudioManager.STREAM_MUSIC, BEEP_VOLUME).also { toneGenerator = it }
            generator.startTone(ToneGenerator.TONE_PROP_BEEP, durationMs)
        } catch (e: RuntimeException) {
            // ToneGenerator throws if the audio system can't allocate a tone;
            // a missed beep isn't worth crashing the finder over.
            Log.w(TAG, "Beep failed: ${e.message}")
        }
    }

    fun vibrate(durationMs: Long) {
        val v = vibrator ?: return
        if (!v.hasVibrator()) return

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            v.vibrate(VibrationEffect.createOneShot(durationMs, VibrationEffect.DEFAULT_AMPLITUDE))
        } else {
            @Suppress("DEPRECATION")
            v.vibrate(durationMs)
        }
    }

    fun release() {
        toneGenerator?.release()
        toneGenerator = null
    }
}
