// Display helpers for the device-details screen. Pure Dart, unit-tested.

// Every Bluetooth SIG-assigned 16-bit UUID is this 128-bit base with the
// 16-bit value in the xxxx slot: 0000xxxx-0000-1000-8000-00805f9b34fb.
final _sigBaseUuid = RegExp(
  r'^0000([0-9a-f]{4})-0000-1000-8000-00805f9b34fb$',
  caseSensitive: false,
);

// Only 0x1800–0x18FF are GATT services the SIG actually defines. Many vendors
// reuse the SIG base UUID for their own 16-bit values (0xFF10, 0xFFE0, ...),
// so matching the base alone would mislabel those as "standard".
bool isStandardUuid(String uuid) {
  final match = _sigBaseUuid.firstMatch(uuid);
  if (match == null) return false;
  final value = int.parse(match.group(1)!, radix: 16);
  return value >= 0x1800 && value <= 0x18FF;
}

// "00001800-0000-1000-8000-00805f9b34fb" → "0x1800";
// a vendor 128-bit UUID keeps its first and last groups:
// "f3c9b733-e512-4590-ba98-6b7d4d27e966" → "f3c9b733…6b7d4d27e966".
String shortUuid(String uuid) {
  final standard = _sigBaseUuid.firstMatch(uuid);
  if (standard != null) return '0x${standard.group(1)!.toUpperCase()}';

  final groups = uuid.split('-');
  if (groups.length == 5) return '${groups.first}…${groups.last}';
  return uuid;
}

// Platform errors reach the UI as `PlatformException(CODE, message, ...)`
// strings. Show the human-readable message, with a plain-language hint for
// the failure users actually hit most: devices refusing the connection.
String friendlyConnectionError(String? raw) {
  if (raw == null || raw.trim().isEmpty) {
    return 'The connection failed for an unknown reason.';
  }

  final match =
      RegExp(r'PlatformException\(([A-Z_]+),\s*([^,]*)').firstMatch(raw);
  final code = match?.group(1);
  final message = match?.group(2)?.trim();

  // Codes match what BleGattManager.kt actually sends; a connect timeout
  // arrives as CONNECT_FAILED with a "Timed out" message.
  return switch (code) {
    'CONNECT_FAILED' when message?.startsWith('Timed out') ?? false =>
      "The device didn't respond in time. Move closer and try again.",
    'CONNECT_FAILED' =>
      "The device didn't accept the connection. Many phones and laptops "
          'refuse connections from devices they are not paired with.',
    'DISCOVERY_FAILED' =>
      'Connected, but the device did not share its services.',
    'PERMISSION_DENIED' =>
      'Bluetooth connect permission is missing. Allow it in app settings.',
    'BT_DISABLED' => 'Bluetooth is off. Turn it on and try again.',
    _ when message != null && message.isNotEmpty && message != 'null' =>
      message,
    _ => raw,
  };
}
