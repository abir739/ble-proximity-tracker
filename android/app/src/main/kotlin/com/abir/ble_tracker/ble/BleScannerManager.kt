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
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.Log
import io.flutter.plugin.common.EventChannel

class BleScannerManager(private val context: Context) {

    companion object {
        private const val TAG = "BleScannerManager"
        private const val SMOOTHING_ALPHA = 0.3

        // Android silently downgrades a long-running *unfiltered* scan to
        // "opportunistic" mode (results only arrive when some other app is
        // scanning): after 30 min on stock Android, after just 5 min on the
        // Samsung test device (seen in logcat as handleRegularScanTimeout).
        // Restarting before that limit keeps results flowing. 4 min also stays
        // far below Android's other limit: max 5 scan starts per 30 s.
        private const val SCAN_RESTART_INTERVAL_MS = 4 * 60 * 1000L

        // Bluetooth SIG-assigned company identifiers — a small, high-confidence
        // subset (not the full ~4000-entry registry) used only to turn an
        // unnamed advertisement into a friendlier "Apple Device" style label.
        // Advertising-data type for "Appearance" (Bluetooth Core Spec Supplement).
        private const val AD_TYPE_APPEARANCE = 0x19
        private const val MICROSOFT_COMPANY_ID = 0x0006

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
    private var scanSettings: ScanSettings? = null

    // Names of devices paired with this phone, by address. A paired device
    // often advertises no name, but Android remembers the one it had when
    // pairing (or the one the user renamed it to).
    private var pairedNames: Map<String, String> = emptyMap()

    // Main-thread handler: BLE scanner calls and the Flutter event sink are
    // both used from the main thread elsewhere, so the restart runs there too.
    private val restartHandler = Handler(Looper.getMainLooper())
    private val restartScanRunnable = object : Runnable {
        override fun run() {
            restartScan()
            restartHandler.postDelayed(this, SCAN_RESTART_INTERVAL_MS)
        }
    }

    private val scanCallback = object : ScanCallback() {
        override fun onScanResult(callbackType: Int, result: ScanResult) {
            val address = result.device.address
            val rawRssi = result.rssi.toDouble().coerceIn(-100.0, 0.0)
            val smoothedRssi = smoothRssi(address, rawRssi)

            val device = BleDevice(
                name = pairedNames[address]
                    ?: result.device.name
                    ?: result.scanRecord?.deviceName
                    ?: "Unknown",
                isPaired = address in pairedNames,
                address = address,
                rssi = smoothedRssi.toInt(),
                manufacturer = lookupManufacturer(result),
                appearance = parseAppearance(result.scanRecord?.bytes),
                serviceUuids = result.scanRecord?.serviceUuids
                    ?.map { it.uuid.toString() }
                    ?: emptyList(),
                microsoftData = result.scanRecord
                    ?.getManufacturerSpecificData(MICROSOFT_COMPANY_ID),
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
        pairedNames = loadPairedNames()

        val settings = ScanSettings.Builder()
            .setScanMode(ScanSettings.SCAN_MODE_LOW_LATENCY)
            .build()
        scanSettings = settings

        scanner.startScan(null, settings, scanCallback)
        restartHandler.postDelayed(restartScanRunnable, SCAN_RESTART_INTERVAL_MS)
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

    // Stop + start on the same callback. The RSSI cache is deliberately kept,
    // so smoothed distances carry on without a jump; the Dart side never sees
    // the restart, only an uninterrupted stream of results.
    private fun restartScan() {
        if (!isScanning) return
        val scanner = bluetoothAdapter?.bluetoothLeScanner ?: return
        val settings = scanSettings ?: return
        try {
            scanner.stopScan(scanCallback)
            scanner.startScan(null, settings, scanCallback)
            Log.d(TAG, "BLE scan restarted to avoid the unfiltered-scan timeout")
        } catch (e: IllegalStateException) {
            // Bluetooth turned off between checks — the state receiver
            // reports that to Flutter, so there's nothing more to do here.
            Log.w(TAG, "Scan restart skipped: ${e.message}")
        }
    }

    private fun cleanUpState() {
        restartHandler.removeCallbacks(restartScanRunnable)
        scanSettings = null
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

    private fun loadPairedNames(): Map<String, String> = try {
        bluetoothAdapter?.bondedDevices.orEmpty().mapNotNull { device ->
            // getAlias() is the user's rename, from Android 11.
            val label = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                device.alias ?: device.name
            } else {
                device.name
            }
            label?.let { device.address to it }
        }.toMap()
    } catch (e: SecurityException) {
        // BLUETOOTH_CONNECT not granted: fall back to advertised names only.
        emptyMap()
    }

    // Android only exposes Appearance through a parsed API from Android 13, so
    // read it from the raw advertisement bytes, which works on every version.
    // The payload is a list of [length][type][data...] structures, where
    // length counts the type byte plus the data.
    private fun parseAppearance(bytes: ByteArray?): Int? {
        if (bytes == null) return null
        var i = 0
        while (i < bytes.size) {
            val length = bytes[i].toInt() and 0xFF
            if (length == 0) break // zero length marks the end of the data
            val typeIndex = i + 1
            if (typeIndex + length > bytes.size) break // truncated record
            val type = bytes[typeIndex].toInt() and 0xFF
            if (type == AD_TYPE_APPEARANCE && length >= 3) {
                // 16-bit value, little-endian: low byte first.
                val low = bytes[typeIndex + 1].toInt() and 0xFF
                val high = bytes[typeIndex + 2].toInt() and 0xFF
                return (high shl 8) or low
            }
            i += length + 1
        }
        return null
    }

    // Exponential moving average: smooths noisy RSSI readings per device
    private fun smoothRssi(address: String, newRssi: Double): Double {
        val previous = rssiCache[address] ?: newRssi
        val smoothed = SMOOTHING_ALPHA * newRssi + (1 - SMOOTHING_ALPHA) * previous
        rssiCache[address] = smoothed
        return smoothed
    }
}
