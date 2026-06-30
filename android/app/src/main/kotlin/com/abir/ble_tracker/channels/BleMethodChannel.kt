package com.abir.ble_tracker.channels

import android.bluetooth.BluetoothManager
import android.content.Context
import com.abir.ble_tracker.ble.BleScannerManager
import io.flutter.plugin.common.MethodChannel

class BleMethodChannel(
    channel: MethodChannel,
    private val context: Context,
    private val scannerManager: BleScannerManager,
) {

    init {
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "isBluetoothEnabled" -> {
                    val btManager = context.getSystemService(Context.BLUETOOTH_SERVICE) as? BluetoothManager
                    result.success(btManager?.adapter?.isEnabled ?: false)
                }
                "stopScan" -> {
                    scannerManager.stopScan()
                    result.success(null)
                }
                "isScanning" -> {
                    result.success(scannerManager.isScanning())
                }
                else -> result.notImplemented()
            }
        }
    }
}
