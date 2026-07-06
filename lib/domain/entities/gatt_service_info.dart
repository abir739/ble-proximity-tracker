class GattServiceInfo {
  const GattServiceInfo({required this.uuid, this.name});

  final String uuid;
  final String? name;

  String get displayName => name ?? uuid;

  @override
  bool operator ==(Object other) =>
      other is GattServiceInfo && other.uuid == uuid && other.name == name;

  @override
  int get hashCode => Object.hash(uuid, name);
}
