import 'dart:typed_data';

import 'package:ble_tracker/data/datasources/ble_channel_data_source.dart';
import 'package:ble_tracker/data/repositories/ble_repository_impl.dart';
import 'package:ble_tracker/domain/entities/device_type.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockBleChannelDataSource extends Mock implements BleChannelDataSource {}

void main() {
  late _MockBleChannelDataSource dataSource;
  late BleRepositoryImpl repository;

  setUp(() {
    dataSource = _MockBleChannelDataSource();
    repository = BleRepositoryImpl(dataSource);
  });

  Future<DeviceType> typeOf(Map<String, dynamic> raw) async {
    when(() => dataSource.scanResults).thenAnswer((_) => Stream.value(raw));
    return (await repository.scanDevices().first).type;
  }

  const base = {'name': 'Unknown', 'address': 'AA:BB', 'rssi': -60};

  test('classifies from the appearance value', () async {
    expect(await typeOf({...base, 'appearance': 0x00C0}), DeviceType.watch);
  });

  test('classifies from advertised service UUIDs', () async {
    expect(
      await typeOf({
        ...base,
        'serviceUuids': <Object?>['00001812-0000-1000-8000-00805f9b34fb'],
      }),
      DeviceType.input,
    );
  });

  test('classifies from Microsoft beacon bytes', () async {
    expect(
      await typeOf({
        ...base,
        'microsoftData': Uint8List.fromList([0x01, 0x09, 0x20]),
      }),
      DeviceType.computer,
    );
  });

  test('passes the paired flag through, defaulting to false', () async {
    when(
      () => dataSource.scanResults,
    ).thenAnswer((_) => Stream.value({...base, 'isPaired': true}));
    expect((await repository.scanDevices().first).isPaired, isTrue);

    when(() => dataSource.scanResults).thenAnswer((_) => Stream.value(base));
    expect((await repository.scanDevices().first).isPaired, isFalse);
  });

  test(
    'maps classic search results, including missing RSSI and name',
    () async {
      when(() => dataSource.discoverClassicDevices()).thenAnswer(
        (_) async => [
          {
            'name': 'MDR-ZX330BT',
            'address': 'AA:BB',
            'rssi': -58,
            'deviceClass': 0x0418,
            'isPaired': true,
          },
          {'address': 'CC:DD'},
        ],
      );

      final devices = await repository.discoverClassicDevices();

      expect(devices[0].name, 'MDR-ZX330BT');
      expect(devices[0].type, DeviceType.audio);
      expect(devices[0].isPaired, isTrue);
      expect(devices[0].rssi, -58);
      expect(devices[1].name, 'Unknown');
      expect(devices[1].rssi, isNull);
      expect(devices[1].type, DeviceType.unknown);
    },
  );

  test('missing fields mean unknown, not a crash', () async {
    expect(await typeOf(base), DeviceType.unknown);
  });
}
