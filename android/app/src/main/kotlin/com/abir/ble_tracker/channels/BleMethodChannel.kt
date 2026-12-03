package com.abir.ble_tracker.channels

import android.bluetooth.BluetoothManager
import android.content.Context
import com.abir.ble_tracker.ble.BleGattManager
import com.abir.ble_tracker.ble.BleScannerManager
import com.abir.ble_tracker.ble.ClassicDiscoveryManager
import io.flutter.plugin.common.MethodChannel

class BleMethodChannel(
    channel: MethodChannel,
    private val context: Context,
    private val scannerManager: BleScannerManager,
    private val gattManager: BleGattManager,
    private val classicDiscoveryManager: ClassicDiscoveryManager,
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
                "connectAndDiscoverServices" -> {
                    val address = call.argument<String>("address")
                    if (address == null) {
                        result.error("INVALID_ARGUMENT", "address is required", null)
                    } else {
                        gattManager.connectAndDiscoverServices(address, result)
                    }
                }
                "disconnectGatt" -> gattManager.disconnectGatt(result)
                "ringDevice" -> gattManager.ringDevice(result)
                // Answers when the ~12 s search ends, with every device found.
                "discoverClassicDevices" -> classicDiscoveryManager.discover(result)
                else -> result.notImplemented()
            }
        }
    }
}
