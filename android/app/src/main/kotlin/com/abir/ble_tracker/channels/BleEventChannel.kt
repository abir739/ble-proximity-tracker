package com.abir.ble_tracker.channels

import com.abir.ble_tracker.ble.BleScannerManager
import io.flutter.plugin.common.EventChannel

class BleEventChannel(
    channel: EventChannel,
    private val scannerManager: BleScannerManager,
) : EventChannel.StreamHandler {

    init {
        channel.setStreamHandler(this)
    }

    // Called when Dart subscribes — starts the BLE scan
    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        scannerManager.startScan(events)
    }

    // Called when Dart cancels the subscription — stops the scan to save battery
    override fun onCancel(arguments: Any?) {
        scannerManager.stopScan()
    }
}
