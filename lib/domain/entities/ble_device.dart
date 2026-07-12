class BleDevice {
  const BleDevice({
    required this.name,
    required this.address,
    required this.rssi,
    this.manufacturer,
  });

  final String name;
  final String address;
  final int rssi;
  final String? manufacturer;

  // Falls back to a manufacturer-based label ("Apple Device") when the
  // advertisement carried no name — friendlier than a bare "Unknown".
  String get displayName =>
      name == 'Unknown' && manufacturer != null ? '$manufacturer Device' : name;

  BleDevice copyWith({int? rssi}) => BleDevice(
        name: name,
        address: address,
        rssi: rssi ?? this.rssi,
        manufacturer: manufacturer,
      );

  @override
  bool operator ==(Object other) =>
      other is BleDevice &&
      other.address == address &&
      other.name == name &&
      other.rssi == rssi &&
      other.manufacturer == manufacturer;

  @override
  int get hashCode => Object.hash(name, address, rssi, manufacturer);

  @override
  String toString() =>
      'BleDevice(name: $name, address: $address, rssi: $rssi, manufacturer: $manufacturer)';
}
