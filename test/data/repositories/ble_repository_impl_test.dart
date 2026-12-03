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

  test('missing fields mean unknown, not a crash', () async {
    expect(await typeOf(base), DeviceType.unknown);
  });
}
