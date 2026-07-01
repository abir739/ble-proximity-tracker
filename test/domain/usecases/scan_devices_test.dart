import 'package:ble_tracker/domain/entities/ble_device.dart';
import 'package:ble_tracker/domain/repositories/ble_repository.dart';
import 'package:ble_tracker/domain/usecases/scan_devices.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockBleRepository extends Mock implements BleRepository {}

void main() {
  late _MockBleRepository repository;
  late ScanDevices useCase;

  setUp(() {
    repository = _MockBleRepository();
    useCase = ScanDevices(repository);
  });

  test('emits devices from the repository stream', () async {
    const device = BleDevice(name: 'Earbuds', address: 'AA:BB', rssi: -60);
    when(() => repository.scanDevices()).thenAnswer(
      (_) => Stream.value(device),
    );

    expect(useCase(), emits(device));
  });

  test('propagates repository stream errors', () async {
    when(() => repository.scanDevices()).thenAnswer(
      (_) => Stream.error(Exception('BT_UNAVAILABLE')),
    );

    expect(useCase(), emitsError(isA<Exception>()));
  });
}
