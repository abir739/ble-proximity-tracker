package com.abir.ble_tracker.ble

data class BleDevice(
    val name: String,
    val address: String,
    val rssi: Int,
    val manufacturer: String? = null,
)

fun BleDevice.toMap(): Map<String, Any?> = mapOf(
    "name" to name,
    "address" to address,
    "rssi" to rssi,
    "manufacturer" to manufacturer,
)
