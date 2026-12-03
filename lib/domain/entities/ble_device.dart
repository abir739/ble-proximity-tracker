import 'device_type.dart';

class BleDevice {
  const BleDevice({
    required this.name,
    required this.address,
    required this.rssi,
    this.manufacturer,
    this.type = DeviceType.unknown,
    this.isPaired = false,
  });

  final String name;
  final String address;
  final int rssi;
  final String? manufacturer;
  final DeviceType type;
  // Paired with this phone; the name then comes from Android's pairing record.
  final bool isPaired;

  // Falls back to a manufacturer-based label ("Apple Device") when the
  // advertisement carried no name — friendlier than a bare "Unknown".
  String get displayName =>
      name == 'Unknown' && manufacturer != null ? '$manufacturer Device' : name;

  BleDevice copyWith({int? rssi}) => BleDevice(
    name: name,
    address: address,
    rssi: rssi ?? this.rssi,
    manufacturer: manufacturer,
    type: type,
    isPaired: isPaired,
  );

  @override
  bool operator ==(Object other) =>
      other is BleDevice &&
      other.address == address &&
      other.name == name &&
      other.rssi == rssi &&
      other.manufacturer == manufacturer &&
      other.type == type &&
      other.isPaired == isPaired;

  @override
  int get hashCode =>
      Object.hash(name, address, rssi, manufacturer, type, isPaired);

  @override
  String toString() =>
      'BleDevice(name: $name, address: $address, rssi: $rssi, manufacturer: $manufacturer, type: ${type.name}, isPaired: $isPaired)';
}
