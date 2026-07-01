import 'package:ble_tracker/domain/entities/ble_device.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BleDevice', () {
    test('equal when name, address, and rssi match', () {
      const a = BleDevice(name: 'Earbuds', address: 'AA:BB', rssi: -60);
      const b = BleDevice(name: 'Earbuds', address: 'AA:BB', rssi: -60);

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
    });

    test('not equal when rssi differs', () {
      const a = BleDevice(name: 'Earbuds', address: 'AA:BB', rssi: -60);
      const b = BleDevice(name: 'Earbuds', address: 'AA:BB', rssi: -70);

      expect(a, isNot(equals(b)));
    });

    test('copyWith replaces only rssi', () {
      const original = BleDevice(name: 'Earbuds', address: 'AA:BB', rssi: -60);
      final updated = original.copyWith(rssi: -55);

      expect(updated.name, original.name);
      expect(updated.address, original.address);
      expect(updated.rssi, -55);
    });
  });
}
