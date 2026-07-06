package com.abir.ble_tracker.ble

import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothManager
import android.bluetooth.le.ScanCallback
import android.bluetooth.le.ScanResult
import android.bluetooth.le.ScanSettings
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.util.Log
import io.flutter.plugin.common.EventChannel

class BleScannerManager(private val context: Context) {

    companion object {
        private const val TAG = "BleScannerManager"
        private const val SMOOTHING_ALPHA = 0.3

        // Bluetooth SIG-assigned company identifiers — a small, high-confidence
        // subset (not the full ~4000-entry registry) used only to turn an
        // unnamed advertisement into a friendlier "Apple Device" style label.
        private val KNOWN_MANUFACTURERS = mapOf(
            0x004C to "Apple",
            0x00E0 to "Google",
            0x0006 to "Microsoft",
        )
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
                manufacturer = lookupManufacturer(result),
            )

            Log.d(TAG, "Found: ${device.name} (${device.address})  RSSI: ${device.rssi} dBm")
            eventSink?.success(device.toMap())
        }

        override fun onScanFailed(errorCode: Int) {
            Log.e(TAG, "Scan failed — error code: $errorCode")
            eventSink?.error("SCAN_FAILED", "BLE scan failed (code $errorCode)", null)
        }
    }

    // Scanning via BluetoothLeScanner doesn't fail on its own when the user
    // disables Bluetooth mid-scan — it just silently stops returning
    // results. This receiver surfaces that as an explicit error instead.
    private val bluetoothStateReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            val state = intent.getIntExtra(BluetoothAdapter.EXTRA_STATE, BluetoothAdapter.ERROR)
            if (state == BluetoothAdapter.STATE_TURNING_OFF || state == BluetoothAdapter.STATE_OFF) {
                Log.w(TAG, "Bluetooth disabled while scanning")
                eventSink?.error("BT_DISABLED", "Bluetooth was turned off", null)
                cleanUpState()
            }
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
        context.registerReceiver(
            bluetoothStateReceiver,
            IntentFilter(BluetoothAdapter.ACTION_STATE_CHANGED),
        )
        isScanning = true
        Log.d(TAG, "BLE scan started")
    }

    fun stopScan() {
        if (!isScanning) return
        bluetoothAdapter?.bluetoothLeScanner?.stopScan(scanCallback)
        cleanUpState()
        Log.d(TAG, "BLE scan stopped")
    }

    private fun cleanUpState() {
        isScanning = false
        eventSink = null
        rssiCache.clear()
        unregisterBluetoothStateReceiver()
    }

    private fun unregisterBluetoothStateReceiver() {
        try {
            context.unregisterReceiver(bluetoothStateReceiver)
        } catch (e: IllegalArgumentException) {
            // Already unregistered — safe to ignore.
        }
    }

    fun isScanning(): Boolean = isScanning

    // Advertisements often carry a manufacturer ID even when no device name
    // is present — this gives a friendlier fallback than a bare "Unknown".
    private fun lookupManufacturer(result: ScanResult): String? {
        val manufacturerData = result.scanRecord?.manufacturerSpecificData ?: return null
        if (manufacturerData.size() == 0) return null
        return KNOWN_MANUFACTURERS[manufacturerData.keyAt(0)]
    }

    // Exponential moving average: smooths noisy RSSI readings per device
    private fun smoothRssi(address: String, newRssi: Double): Double {
        val previous = rssiCache[address] ?: newRssi
        val smoothed = SMOOTHING_ALPHA * newRssi + (1 - SMOOTHING_ALPHA) * previous
        rssiCache[address] = smoothed
        return smoothed
    }
}
