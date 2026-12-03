import '../entities/device_type.dart';

// Guesses a device's type from what it advertises, most reliable source first:
//
// 1. The GAP "Appearance" value (AD type 0x19) — the device stating its own
//    category. Bits 15..6 hold the category, bits 5..0 a sub-category.
// 2. Standard 16-bit service UUIDs that only make sense for one kind of
//    device (e.g. Heart Rate → health sensor).
// 3. Microsoft's "CDP" beacon, which Windows PCs broadcast and which carries
//    a device-type byte (documented in Microsoft's [MS-CDP] specification).
//
// Many devices advertise neither, so DeviceType.unknown is the common result.
DeviceType classifyDevice({
  int? appearance,
  List<String> serviceUuids = const [],
  List<int>? microsoftData,
}) {
  final fromAppearance = appearance == null
      ? null
      : _byAppearanceCategory[appearance >> 6];
  if (fromAppearance != null) return fromAppearance;

  for (final uuid in serviceUuids) {
    final type = _byService[_shortUuidOf(uuid)];
    if (type != null) return type;
  }

  return _fromMicrosoftBeacon(microsoftData) ?? DeviceType.unknown;
}

// [MS-CDP] Bluetooth advertising beacon, bytes after the company ID:
// [0] scenario type, 0x01 for this beacon; [1] version (high bits) and
// device type (low 5 bits). Other Microsoft payloads (e.g. Swift Pair
// accessories) use a different scenario type and are ignored.
DeviceType? _fromMicrosoftBeacon(List<int>? data) {
  if (data == null || data.length < 2 || data[0] != 0x01) return null;
  return _byMicrosoftDeviceType[data[1] & 0x1F];
}

// [MS-CDP] device types, only the ones that map to an icon we show.
const _byMicrosoftDeviceType = <int, DeviceType>{
  6: DeviceType.phone, // iPhone
  8: DeviceType.phone, // Android
  9: DeviceType.computer, // Windows desktop
  11: DeviceType.phone, // Windows phone
  12: DeviceType.computer, // Linux
  15: DeviceType.computer, // Windows laptop
  16: DeviceType.computer, // Windows tablet
};

// Bluetooth SIG Assigned Numbers, "Appearance Values" — category part only.
const _byAppearanceCategory = <int, DeviceType>{
  0x001: DeviceType.phone,
  0x002: DeviceType.computer,
  0x003: DeviceType.watch,
  0x008: DeviceType.tag,
  0x009: DeviceType.tag, // keyring
  0x00A: DeviceType.audio, // media player
  0x00C: DeviceType.health, // thermometer
  0x00D: DeviceType.health, // heart rate sensor
  0x00E: DeviceType.health, // blood pressure
  0x00F: DeviceType.input, // HID: keyboard, mouse, gamepad...
  0x010: DeviceType.health, // glucose meter
  0x011: DeviceType.health, // running/walking sensor
  0x012: DeviceType.health, // cycling sensor
  0x021: DeviceType.audio, // audio sink (speaker)
  0x022: DeviceType.audio, // audio source (microphone)
  0x025: DeviceType.audio, // wearable audio (earbuds, headphones)
  0x029: DeviceType.audio, // hearing aid
  0x031: DeviceType.health, // pulse oximeter
  0x032: DeviceType.health, // weight scale
};

// Bluetooth SIG GATT services that identify a device kind on their own.
const _byService = <int, DeviceType>{
  0x1808: DeviceType.health, // Glucose
  0x1809: DeviceType.health, // Health Thermometer
  0x180D: DeviceType.health, // Heart Rate
  0x1810: DeviceType.health, // Blood Pressure
  0x1812: DeviceType.input, // Human Interface Device
  0x1814: DeviceType.health, // Running Speed and Cadence
  0x1816: DeviceType.health, // Cycling Speed and Cadence
  0x181D: DeviceType.health, // Weight Scale
  0x184E: DeviceType.audio, // Audio Stream Control (LE Audio)
  0x1850: DeviceType.audio, // Published Audio Capabilities (LE Audio)
};

// "0000180d-0000-1000-8000-00805f9b34fb" → 0x180D. Returns null for vendor
// (non-SIG-base) UUIDs, which say nothing about the device kind.
int? _shortUuidOf(String uuid) {
  final lower = uuid.toLowerCase();
  if (lower.length != 36 ||
      !lower.startsWith('0000') ||
      !lower.endsWith('-0000-1000-8000-00805f9b34fb')) {
    return null;
  }
  return int.tryParse(lower.substring(4, 8), radix: 16);
}

// Bluetooth Classic devices report a "Class of Device" instead of an
// Appearance. Android's BluetoothClass.getDeviceClass() gives the major class
// (bits 12..8) and minor class (bits 7..2) together, e.g. 0x0418 = headphones.
DeviceType classifyClassicDevice(int? deviceClass) {
  if (deviceClass == null) return DeviceType.unknown;
  return switch (deviceClass & 0x1F00) {
    0x0100 => DeviceType.computer,
    0x0200 => DeviceType.phone,
    // Audio/video holds both headphones and TVs, so the minor class decides.
    0x0400 => _audioVideoMinor[deviceClass] ?? DeviceType.unknown,
    0x0500 => DeviceType.input, // peripheral: keyboard, mouse, gamepad
    0x0700 => DeviceType.watch, // wearable
    0x0900 => DeviceType.health,
    _ => DeviceType.unknown,
  };
}

// android.bluetooth.BluetoothClass.Device.AUDIO_VIDEO_* values.
const _audioVideoMinor = <int, DeviceType>{
  0x0404: DeviceType.audio, // wearable headset
  0x0408: DeviceType.audio, // hands-free
  0x0414: DeviceType.audio, // loudspeaker
  0x0418: DeviceType.audio, // headphones
  0x041C: DeviceType.audio, // portable audio
  0x0420: DeviceType.audio, // car audio
  0x0428: DeviceType.audio, // hi-fi audio
  0x0424: DeviceType.tv, // set-top box
  0x0438: DeviceType.tv, // video monitor
  0x043C: DeviceType.tv, // video display and loudspeaker (a TV)
};
