package com.abir.ble_tracker.ble

// Raw facts from one advertisement. Deciding what kind of device this is
// happens in Dart (classifyDevice), where it can be unit tested.
data class BleDevice(
    val name: String,
    val address: String,
    val rssi: Int,
    val manufacturer: String? = null,
    val appearance: Int? = null,
    val serviceUuids: List<String> = emptyList(),
    // Manufacturer data under Microsoft's company ID (0x0006), without the ID.
    val microsoftData: ByteArray? = null,
    val isPaired: Boolean = false,
)

fun BleDevice.toMap(): Map<String, Any?> = mapOf(
    "name" to name,
    "address" to address,
    "rssi" to rssi,
    "manufacturer" to manufacturer,
    "appearance" to appearance,
    "serviceUuids" to serviceUuids,
    "microsoftData" to microsoftData,
    "isPaired" to isPaired,
)
