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
      const original = BleDevice(
        name: 'Earbuds',
        address: 'AA:BB',
        rssi: -60,
        manufacturer: 'Apple',
      );
      final updated = original.copyWith(rssi: -55);

      expect(updated.name, original.name);
      expect(updated.address, original.address);
      expect(updated.rssi, -55);
      expect(updated.manufacturer, original.manufacturer);
    });

    test('manufacturer defaults to null and participates in equality', () {
      const withoutManufacturer = BleDevice(name: 'Unknown', address: 'AA:BB', rssi: -60);
      const withManufacturer = BleDevice(
        name: 'Unknown',
        address: 'AA:BB',
        rssi: -60,
        manufacturer: 'Apple',
      );

      expect(withoutManufacturer.manufacturer, isNull);
      expect(withoutManufacturer, isNot(equals(withManufacturer)));
    });

    test('displayName falls back to manufacturer only when name is Unknown', () {
      const namedDevice = BleDevice(name: 'Earbuds', address: 'AA:BB', rssi: -60);
      const unknownWithManufacturer = BleDevice(
        name: 'Unknown',
        address: 'AA:BB',
        rssi: -60,
        manufacturer: 'Apple',
      );
      const unknownWithoutManufacturer = BleDevice(name: 'Unknown', address: 'AA:BB', rssi: -60);

      expect(namedDevice.displayName, 'Earbuds');
      expect(unknownWithManufacturer.displayName, 'Apple Device');
      expect(unknownWithoutManufacturer.displayName, 'Unknown');
    });
  });
}
