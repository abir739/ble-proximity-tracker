// Bluetooth SIG-assigned 16-bit service UUIDs, expanded to their full
// 128-bit form. A small, high-confidence subset (not the full registry) —
// unrecognized UUIDs pass through unnamed rather than guessing.
class LookupServiceName {
  const LookupServiceName();

  static const _knownServices = {
    '00001800-0000-1000-8000-00805f9b34fb': 'Generic Access',
    '00001801-0000-1000-8000-00805f9b34fb': 'Generic Attribute',
    '00001802-0000-1000-8000-00805f9b34fb': 'Immediate Alert',
    '0000180a-0000-1000-8000-00805f9b34fb': 'Device Information',
    '0000180f-0000-1000-8000-00805f9b34fb': 'Battery Service',
  };

  String? call(String uuid) => _knownServices[uuid.toLowerCase()];
}
