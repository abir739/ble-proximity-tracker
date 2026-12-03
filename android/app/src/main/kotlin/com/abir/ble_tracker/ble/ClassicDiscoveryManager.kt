package com.abir.ble_tracker.ble

import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothClass
import android.bluetooth.BluetoothDevice
import android.bluetooth.BluetoothManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.Log
import io.flutter.plugin.common.MethodChannel

// One-shot search for Bluetooth *Classic* devices (headphones, speakers, cars).
// The BLE scanner can't see these: they don't send BLE advertisements, and
// they only answer a Classic search while discoverable (usually pairing mode).
//
// Android's search takes about 12 s and reports devices through broadcasts.
// We collect them and answer the Flutter call once, when the search ends.
class ClassicDiscoveryManager(private val context: Context) {

    companion object {
        private const val TAG = "ClassicDiscovery"
        // Safety net in case DISCOVERY_FINISHED never arrives.
        private const val TIMEOUT_MS = 20_000L
    }

    private val adapter: BluetoothAdapter? by lazy {
        (context.getSystemService(Context.BLUETOOTH_SERVICE) as? BluetoothManager)?.adapter
    }

    private val handler = Handler(Looper.getMainLooper())
    private val found = linkedMapOf<String, Map<String, Any?>>()
    private var pendingResult: MethodChannel.Result? = null
    private val timeoutRunnable = Runnable { finish() }

    private val receiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            when (intent.action) {
                BluetoothDevice.ACTION_FOUND -> onDeviceFound(intent)
                BluetoothAdapter.ACTION_DISCOVERY_FINISHED -> finish()
            }
        }
    }

    fun discover(result: MethodChannel.Result) {
        if (pendingResult != null) {
            result.error("DISCOVERY_IN_PROGRESS", "A classic search is already running", null)
            return
        }
        val bt = adapter
        if (bt == null || !bt.isEnabled) {
            result.error("BT_DISABLED", "Bluetooth is off", null)
            return
        }

        found.clear()
        pendingResult = result
        context.registerReceiver(
            receiver,
            IntentFilter().apply {
                addAction(BluetoothDevice.ACTION_FOUND)
                addAction(BluetoothAdapter.ACTION_DISCOVERY_FINISHED)
            },
        )

        try {
            // A search left running (e.g. by another app) would swallow ours.
            if (bt.isDiscovering) bt.cancelDiscovery()
            if (!bt.startDiscovery()) {
                fail("DISCOVERY_FAILED", "Android refused to start the search")
                return
            }
        } catch (e: SecurityException) {
            fail("PERMISSION_DENIED", "Bluetooth permission missing")
            return
        }
        handler.postDelayed(timeoutRunnable, TIMEOUT_MS)
    }

    fun cancel() {
        if (pendingResult == null) return
        try {
            adapter?.cancelDiscovery()
        } catch (e: SecurityException) {
            // Nothing to cancel without permission.
        }
        finish()
    }

    private fun onDeviceFound(intent: Intent) {
        val device = intent.deviceExtra() ?: return
        try {
            // The search also reports BLE-only devices; the BLE scan already
            // shows those, live, so skip them here to avoid duplicates.
            if (device.type == BluetoothDevice.DEVICE_TYPE_LE) return

            val rssi = intent.getShortExtra(BluetoothDevice.EXTRA_RSSI, Short.MIN_VALUE)
            val bluetoothClass = intent.classExtra() ?: device.bluetoothClass
            found[device.address] = mapOf(
                "name" to (intent.getStringExtra(BluetoothDevice.EXTRA_NAME)
                    ?: device.name ?: "Unknown"),
                "address" to device.address,
                "rssi" to if (rssi == Short.MIN_VALUE) null else rssi.toInt(),
                // Major + minor class together, e.g. 0x0418 = headphones.
                "deviceClass" to bluetoothClass?.deviceClass,
                "isPaired" to (device.bondState == BluetoothDevice.BOND_BONDED),
            )
        } catch (e: SecurityException) {
            Log.w(TAG, "No permission to read device details: ${e.message}")
        }
    }

    // Called once per search, from DISCOVERY_FINISHED, the timeout or cancel().
    private fun finish() {
        val result = pendingResult ?: return
        cleanUp()
        result.success(found.values.toList())
    }

    private fun fail(code: String, message: String) {
        val result = pendingResult ?: return
        cleanUp()
        result.error(code, message, null)
    }

    private fun cleanUp() {
        pendingResult = null
        handler.removeCallbacks(timeoutRunnable)
        try {
            context.unregisterReceiver(receiver)
        } catch (e: IllegalArgumentException) {
            // Already unregistered.
        }
    }

    // getParcelableExtra(String) is deprecated from Android 13 in favour of a
    // typed version; use whichever this Android version has.
    private fun Intent.deviceExtra(): BluetoothDevice? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            getParcelableExtra(BluetoothDevice.EXTRA_DEVICE, BluetoothDevice::class.java)
        } else {
            @Suppress("DEPRECATION")
            getParcelableExtra(BluetoothDevice.EXTRA_DEVICE)
        }

    private fun Intent.classExtra(): BluetoothClass? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            getParcelableExtra(BluetoothDevice.EXTRA_CLASS, BluetoothClass::class.java)
        } else {
            @Suppress("DEPRECATION")
            getParcelableExtra(BluetoothDevice.EXTRA_CLASS)
        }
}
