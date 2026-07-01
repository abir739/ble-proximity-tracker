class BleDevice {
  const BleDevice({
    required this.name,
    required this.address,
    required this.rssi,
  });

  final String name;
  final String address;
  final int rssi;

  BleDevice copyWith({int? rssi}) => BleDevice(
        name: name,
        address: address,
        rssi: rssi ?? this.rssi,
      );

  @override
  bool operator ==(Object other) =>
      other is BleDevice &&
      other.address == address &&
      other.name == name &&
      other.rssi == rssi;

  @override
  int get hashCode => Object.hash(name, address, rssi);

  @override
  String toString() => 'BleDevice(name: $name, address: $address, rssi: $rssi)';
}
