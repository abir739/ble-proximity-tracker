package com.abir.ble_tracker.ble

import android.Manifest
import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothDevice
import android.bluetooth.BluetoothGatt
import android.bluetooth.BluetoothGattCallback
import android.bluetooth.BluetoothGattCharacteristic
import android.bluetooth.BluetoothManager
import android.bluetooth.BluetoothStatusCodes
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.Log
import androidx.core.content.ContextCompat
import io.flutter.plugin.common.MethodChannel
import java.util.UUID

// Manages a single GATT connection at a time: connect -> discover services ->
// (later) ring -> disconnect. Kept deliberately simple (one connection, one
// operation in flight) since this app only ever inspects one device at a
// time from a single "device detail" screen.
//
// Concurrency model: BluetoothGattCallback methods fire on a Binder thread.
// Every one of them does nothing but post to mainHandler — all state reads/
// writes and all MethodChannel.Result calls happen inside the handleXxx
// methods, which therefore only ever run on the main thread (the same
// thread the public entry points below are already called from by
// BleMethodChannel). This confines all mutable state to one thread, so no
// locks/synchronization are needed anywhere in this class.
class BleGattManager(private val context: Context) {

    private enum class GattOperation { CONNECTING, DISCOVERING_SERVICES, RINGING }

    companion object {
        private const val TAG = "BleGattManager"
        private const val CONNECT_TIMEOUT_MS = 15_000L
        private const val DISCOVERY_TIMEOUT_MS = 10_000L
        private const val WRITE_TIMEOUT_MS = 5_000L

        private val IMMEDIATE_ALERT_SERVICE_UUID: UUID =
            UUID.fromString("00001802-0000-1000-8000-00805f9b34fb")
        private val ALERT_LEVEL_CHARACTERISTIC_UUID: UUID =
            UUID.fromString("00002a06-0000-1000-8000-00805f9b34fb")
        private const val ALERT_LEVEL_HIGH: Byte = 0x02
    }

    private val bluetoothAdapter by lazy {
        (context.getSystemService(Context.BLUETOOTH_SERVICE) as? BluetoothManager)?.adapter
    }
    private val mainHandler = Handler(Looper.getMainLooper())

    private var bluetoothGatt: BluetoothGatt? = null
    private var currentOperation: GattOperation? = null
    private var pendingResult: MethodChannel.Result? = null
    private var pendingTimeout: Runnable? = null
    // Whether the in-flight ring write expects an ack. A "no response" write
    // has no BLE-spec-guaranteed callback, so a timeout for one means
    // success (nothing to wait for), not failure.
    private var pendingWriteExpectsResponse: Boolean = true

    private val gattCallback = object : BluetoothGattCallback() {
        override fun onConnectionStateChange(gatt: BluetoothGatt, status: Int, newState: Int) {
            mainHandler.post { handleConnectionStateChange(gatt, status, newState) }
        }

        override fun onServicesDiscovered(gatt: BluetoothGatt, status: Int) {
            mainHandler.post { handleServicesDiscovered(gatt, status) }
        }

        override fun onCharacteristicWrite(
            gatt: BluetoothGatt,
            characteristic: BluetoothGattCharacteristic,
            status: Int,
        ) {
            mainHandler.post { handleCharacteristicWrite(gatt, characteristic, status) }
        }
    }

    fun connectAndDiscoverServices(address: String, result: MethodChannel.Result) {
        if (!hasBluetoothConnectPermission()) {
            result.error("PERMISSION_DENIED", "BLUETOOTH_CONNECT not granted", null)
            return
        }

        val adapter = bluetoothAdapter
        if (adapter == null || !adapter.isEnabled) {
            result.error("BT_DISABLED", "Bluetooth is off or unavailable", null)
            return
        }

        if (!BluetoothAdapter.checkBluetoothAddress(address)) {
            result.error("INVALID_ADDRESS", "Not a valid BLE address: $address", null)
            return
        }

        supersedePendingOperation()
        teardownConnection()

        val device = try {
            adapter.getRemoteDevice(address)
        } catch (e: IllegalArgumentException) {
            result.error("INVALID_ADDRESS", "Not a valid BLE address: $address", null)
            return
        }

        currentOperation = GattOperation.CONNECTING
        pendingResult = result
        scheduleTimeout(CONNECT_TIMEOUT_MS) { onConnectTimeout() }

        val gatt = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            device.connectGatt(context, false, gattCallback, BluetoothDevice.TRANSPORT_LE)
        } else {
            @Suppress("DEPRECATION")
            device.connectGatt(context, false, gattCallback)
        }

        if (gatt == null) {
            finishError("CONNECT_FAILED", "connectGatt returned null")
            return
        }
        bluetoothGatt = gatt
    }

    // No address argument — operates on the connection already opened by
    // connectAndDiscoverServices. Always resolves via result.success(map)
    // once past preconditions; result.error is reserved for calls made
    // under the wrong conditions (not connected, already busy), never for
    // "we asked the device and it said no" outcomes.
    fun ringDevice(result: MethodChannel.Result) {
        if (!hasBluetoothConnectPermission()) {
            result.error("PERMISSION_DENIED", "BLUETOOTH_CONNECT not granted", null)
            return
        }
        if (currentOperation != null) {
            result.error("OPERATION_IN_PROGRESS", "Another GATT operation is already running", null)
            return
        }
        val gatt = bluetoothGatt
        if (gatt == null) {
            result.error("NOT_CONNECTED", "No active GATT connection", null)
            return
        }

        val service = gatt.getService(IMMEDIATE_ALERT_SERVICE_UUID)
        val characteristic = service?.getCharacteristic(ALERT_LEVEL_CHARACTERISTIC_UUID)
        if (characteristic == null) {
            result.success(mapOf("outcome" to "unsupported"))
            return
        }

        val supportsWriteWithResponse =
            characteristic.properties and BluetoothGattCharacteristic.PROPERTY_WRITE != 0
        val supportsWriteNoResponse =
            characteristic.properties and BluetoothGattCharacteristic.PROPERTY_WRITE_NO_RESPONSE != 0
        if (!supportsWriteWithResponse && !supportsWriteNoResponse) {
            result.success(mapOf("outcome" to "unsupported"))
            return
        }

        val writeType = if (supportsWriteWithResponse) {
            BluetoothGattCharacteristic.WRITE_TYPE_DEFAULT
        } else {
            BluetoothGattCharacteristic.WRITE_TYPE_NO_RESPONSE
        }
        pendingWriteExpectsResponse = supportsWriteWithResponse

        val value = byteArrayOf(ALERT_LEVEL_HIGH)
        val started = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            gatt.writeCharacteristic(characteristic, value, writeType) == BluetoothStatusCodes.SUCCESS
        } else {
            @Suppress("DEPRECATION")
            characteristic.writeType = writeType
            @Suppress("DEPRECATION")
            characteristic.value = value
            @Suppress("DEPRECATION")
            gatt.writeCharacteristic(characteristic)
        }

        if (!started) {
            result.success(mapOf("outcome" to "failed", "reason" to "write_not_initiated"))
            return
        }

        currentOperation = GattOperation.RINGING
        pendingResult = result
        scheduleTimeout(WRITE_TIMEOUT_MS) { onWriteTimeout() }
    }

    fun disconnectGatt(result: MethodChannel.Result) {
        supersedePendingOperation()
        teardownConnection()
        result.success(null)
    }

    // Called from MainActivity.onDestroy() — no Result to resolve, just
    // release the native resource so it can't leak past the Activity.
    fun release() {
        supersedePendingOperation()
        teardownConnection()
    }

    private fun handleConnectionStateChange(gatt: BluetoothGatt, status: Int, newState: Int) {
        if (gatt !== bluetoothGatt) return // stale callback from a torn-down connection

        if (status != BluetoothGatt.GATT_SUCCESS) {
            // Common undocumented statuses: 133/8/19 usually mean the device
            // was out of range or dropped the link during connect/discovery.
            Log.w(TAG, "GATT error, status=$status, newState=$newState")
            teardownConnection()
            failCurrentOperation("GATT error, status=$status")
            return
        }

        if (newState == BluetoothGatt.STATE_CONNECTED) {
            if (currentOperation == GattOperation.CONNECTING) {
                scheduleTimeout(DISCOVERY_TIMEOUT_MS) { onDiscoveryTimeout() }
                currentOperation = GattOperation.DISCOVERING_SERVICES
                if (!gatt.discoverServices()) {
                    teardownConnection()
                    finishError("DISCOVERY_FAILED", "discoverServices() returned false")
                }
            }
            // else: spurious re-notification while already connected — ignore.
        } else if (newState == BluetoothGatt.STATE_DISCONNECTED) {
            teardownConnection()
            failCurrentOperation("Disconnected during operation")
            // If currentOperation was null, this was an idle drop (connected,
            // then device wandered off before any further call) — the next
            // connectAndDiscoverServices/ringDevice call will see
            // bluetoothGatt == null and report accordingly.
        }
    }

    // Resolves whatever operation (if any) was in flight when the
    // connection failed/dropped. A ring write in progress resolves via its
    // tri-state success contract ("failed", not an error); connect/discovery
    // failures resolve as a real error, since there's no partial-success
    // concept for those.
    private fun failCurrentOperation(reason: String) {
        if (currentOperation == GattOperation.RINGING) {
            finishSuccess(mapOf("outcome" to "failed", "reason" to reason))
        } else if (currentOperation != null) {
            finishError("CONNECT_FAILED", reason)
        }
    }

    private fun handleServicesDiscovered(gatt: BluetoothGatt, status: Int) {
        if (gatt !== bluetoothGatt) return
        if (currentOperation != GattOperation.DISCOVERING_SERVICES) return

        if (status == BluetoothGatt.GATT_SUCCESS) {
            finishSuccess(gatt.services.map { it.uuid.toString() })
        } else {
            teardownConnection()
            finishError("DISCOVERY_FAILED", "status=$status")
        }
    }

    private fun handleCharacteristicWrite(
        gatt: BluetoothGatt,
        characteristic: BluetoothGattCharacteristic,
        status: Int,
    ) {
        if (gatt !== bluetoothGatt) return
        if (currentOperation != GattOperation.RINGING) return
        if (characteristic.uuid != ALERT_LEVEL_CHARACTERISTIC_UUID) return

        if (status == BluetoothGatt.GATT_SUCCESS) {
            finishSuccess(mapOf("outcome" to "success"))
        } else {
            finishSuccess(mapOf("outcome" to "failed", "reason" to "gatt_error", "gattStatus" to status))
        }
    }

    private fun onConnectTimeout() {
        if (currentOperation != GattOperation.CONNECTING) return
        teardownConnection()
        finishError("CONNECT_FAILED", "Timed out waiting to connect")
    }

    private fun onDiscoveryTimeout() {
        if (currentOperation != GattOperation.DISCOVERING_SERVICES) return
        teardownConnection()
        finishError("DISCOVERY_FAILED", "Timed out waiting for service discovery")
    }

    private fun onWriteTimeout() {
        if (currentOperation != GattOperation.RINGING) return
        // A "write no response" has no BLE-spec-guaranteed ack, so a timeout
        // there is the expected/normal case, not a failure.
        if (pendingWriteExpectsResponse) {
            finishSuccess(mapOf("outcome" to "failed", "reason" to "timeout"))
        } else {
            finishSuccess(mapOf("outcome" to "success"))
        }
    }

    private fun supersedePendingOperation() {
        cancelTimeout()
        val op = currentOperation
        val result = pendingResult ?: return
        pendingResult = null
        currentOperation = null
        if (op == GattOperation.RINGING) {
            result.success(mapOf("outcome" to "failed", "reason" to "cancelled"))
        } else {
            result.error("CANCELLED", "Superseded by a new request", null)
        }
    }

    // Immediate, synchronous disconnect()+close() rather than waiting for a
    // STATE_DISCONNECTED callback first — close() is documented safe to call
    // regardless of connection state, and the `gatt !== bluetoothGatt` guard
    // above makes any late callback for this torn-down object harmless.
    private fun teardownConnection() {
        val gatt = bluetoothGatt
        bluetoothGatt = null
        if (gatt != null) {
            try {
                gatt.disconnect()
            } catch (e: Exception) {
                Log.w(TAG, "disconnect() failed", e)
            }
            try {
                gatt.close()
            } catch (e: Exception) {
                Log.w(TAG, "close() failed", e)
            }
        }
    }

    private fun finishSuccess(payload: Any?) {
        cancelTimeout()
        val result = pendingResult
        pendingResult = null
        currentOperation = null
        result?.success(payload)
    }

    private fun finishError(code: String, message: String?) {
        cancelTimeout()
        val result = pendingResult
        pendingResult = null
        currentOperation = null
        result?.error(code, message, null)
    }

    private fun scheduleTimeout(ms: Long, onTimeout: () -> Unit) {
        cancelTimeout()
        val runnable = Runnable { onTimeout() }
        pendingTimeout = runnable
        mainHandler.postDelayed(runnable, ms)
    }

    private fun cancelTimeout() {
        pendingTimeout?.let { mainHandler.removeCallbacks(it) }
        pendingTimeout = null
    }

    private fun hasBluetoothConnectPermission(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return true
        return ContextCompat.checkSelfPermission(
            context,
            Manifest.permission.BLUETOOTH_CONNECT,
        ) == PackageManager.PERMISSION_GRANTED
    }
}
