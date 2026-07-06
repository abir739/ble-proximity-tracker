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
