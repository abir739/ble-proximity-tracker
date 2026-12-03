import 'device_type.dart';

// A device found by a Bluetooth Classic search. Unlike BLE devices, these are
// seen once per search (~12 s), so the RSSI is a single reading taken when
// the device answered — not a live signal.
class ClassicDevice {
  const ClassicDevice({
    required this.name,
    required this.address,
    this.rssi,
    this.type = DeviceType.unknown,
    this.isPaired = false,
  });

  final String name;
  final String address;
  final int? rssi;
  final DeviceType type;
  final bool isPaired;

  @override
  bool operator ==(Object other) =>
      other is ClassicDevice &&
      other.name == name &&
      other.address == address &&
      other.rssi == rssi &&
      other.type == type &&
      other.isPaired == isPaired;

  @override
  int get hashCode => Object.hash(name, address, rssi, type, isPaired);
}
