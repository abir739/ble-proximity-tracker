package com.abir.ble_tracker.ble

import android.bluetooth.BluetoothManager
import android.bluetooth.le.ScanCallback
import android.bluetooth.le.ScanResult
import android.bluetooth.le.ScanSettings
import android.content.Context
import android.util.Log
import io.flutter.plugin.common.EventChannel

class BleScannerManager(private val context: Context) {

    companion object {
        private const val TAG = "BleScannerManager"
        private const val SMOOTHING_ALPHA = 0.3
    }

    private val bluetoothAdapter by lazy {
        (context.getSystemService(Context.BLUETOOTH_SERVICE) as? BluetoothManager)?.adapter
    }

    private var eventSink: EventChannel.EventSink? = null
    private val rssiCache = mutableMapOf<String, Double>()
    private var isScanning = false

    private val scanCallback = object : ScanCallback() {
        override fun onScanResult(callbackType: Int, result: ScanResult) {
            val address = result.device.address
            val rawRssi = result.rssi.toDouble().coerceIn(-100.0, 0.0)
            val smoothedRssi = smoothRssi(address, rawRssi)

            val device = BleDevice(
                name = result.device.name ?: "Unknown",
                address = address,
                rssi = smoothedRssi.toInt(),
            )

            Log.d(TAG, "Found: ${device.name} (${device.address})  RSSI: ${device.rssi} dBm")
            eventSink?.success(device.toMap())
        }

        override fun onScanFailed(errorCode: Int) {
            Log.e(TAG, "Scan failed — error code: $errorCode")
            eventSink?.error("SCAN_FAILED", "BLE scan failed (code $errorCode)", null)
        }
    }

    fun startScan(sink: EventChannel.EventSink) {
        if (isScanning) return

        val scanner = bluetoothAdapter?.bluetoothLeScanner
        if (scanner == null) {
            sink.error("BT_UNAVAILABLE", "Bluetooth is off or unavailable", null)
            return
        }

        eventSink = sink
        rssiCache.clear()

        val settings = ScanSettings.Builder()
            .setScanMode(ScanSettings.SCAN_MODE_LOW_LATENCY)
            .build()

        scanner.startScan(null, settings, scanCallback)
        isScanning = true
        Log.d(TAG, "BLE scan started")
    }

    fun stopScan() {
        if (!isScanning) return
        bluetoothAdapter?.bluetoothLeScanner?.stopScan(scanCallback)
        isScanning = false
        eventSink = null
        rssiCache.clear()
        Log.d(TAG, "BLE scan stopped")
    }

    fun isScanning(): Boolean = isScanning

    // Exponential moving average: smooths noisy RSSI readings per device
    private fun smoothRssi(address: String, newRssi: Double): Double {
        val previous = rssiCache[address] ?: newRssi
        val smoothed = SMOOTHING_ALPHA * newRssi + (1 - SMOOTHING_ALPHA) * previous
        rssiCache[address] = smoothed
        return smoothed
    }
}
