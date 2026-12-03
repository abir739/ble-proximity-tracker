package com.abir.ble_tracker

import com.abir.ble_tracker.ble.BleGattManager
import com.abir.ble_tracker.ble.BleScannerManager
import com.abir.ble_tracker.ble.ClassicDiscoveryManager
import com.abir.ble_tracker.channels.BleEventChannel
import com.abir.ble_tracker.channels.BleMethodChannel
import com.abir.ble_tracker.channels.FeedbackMethodChannel
import com.abir.ble_tracker.feedback.FeedbackManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private val methodChannelName = "com.abir.ble_tracker/ble"
    private val eventChannelName = "com.abir.ble_tracker/ble_scan_results"
    private val feedbackChannelName = "com.abir.ble_tracker/feedback"

    private val gattManager by lazy { BleGattManager(applicationContext) }
    private val feedbackManager by lazy { FeedbackManager(applicationContext) }
    private val classicDiscoveryManager by lazy { ClassicDiscoveryManager(applicationContext) }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        val scannerManager = BleScannerManager(applicationContext)

        BleMethodChannel(
            channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, methodChannelName),
            context = applicationContext,
            scannerManager = scannerManager,
            gattManager = gattManager,
            classicDiscoveryManager = classicDiscoveryManager,
        )

        BleEventChannel(
            channel = EventChannel(flutterEngine.dartExecutor.binaryMessenger, eventChannelName),
            scannerManager = scannerManager,
        )

        FeedbackMethodChannel(
            channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, feedbackChannelName),
            feedbackManager = feedbackManager,
        )
    }

    override fun onDestroy() {
        gattManager.release()
        classicDiscoveryManager.cancel()
        feedbackManager.release()
        super.onDestroy()
    }
}
