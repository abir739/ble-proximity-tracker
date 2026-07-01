import 'dart:async';

import 'package:ble_tracker/domain/entities/ble_device.dart';
import 'package:ble_tracker/domain/repositories/ble_repository.dart';
import 'package:ble_tracker/domain/usecases/scan_devices.dart';
import 'package:ble_tracker/presentation/providers/ble_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockBleRepository extends Mock implements BleRepository {}

void main() {
  late _MockBleRepository repository;
  late StreamController<BleDevice> controller;
  late ProviderContainer container;

  setUp(() {
    repository = _MockBleRepository();
    controller = StreamController<BleDevice>.broadcast();
    when(() => repository.scanDevices()).thenAnswer((_) => controller.stream);

    container = ProviderContainer(
      overrides: [
        scanDevicesUseCaseProvider.overrideWith(
          (ref) => ScanDevices(repository),
        ),
      ],
    );
  });

  tearDown(() {
    container.dispose();
    controller.close();
  });

  test('dedups repeated advertisements from the same address', () async {
    container.read(scanNotifierProvider.notifier).startScan();

    controller.add(const BleDevice(name: 'Earbuds', address: 'AA:BB', rssi: -70));
    controller.add(const BleDevice(name: 'Earbuds', address: 'AA:BB', rssi: -55));
    await Future<void>.delayed(Duration.zero);

    final devices = container.read(scanNotifierProvider).devices;
    expect(devices, hasLength(1));
    expect(devices.first.rssi, -55);
  });

  test('sorts devices by strongest signal first', () async {
    container.read(scanNotifierProvider.notifier).startScan();

    controller.add(const BleDevice(name: 'Watch', address: 'CC:DD', rssi: -80));
    controller.add(const BleDevice(name: 'Earbuds', address: 'AA:BB', rssi: -55));
    await Future<void>.delayed(Duration.zero);

    final devices = container.read(scanNotifierProvider).devices;
    expect(devices.map((d) => d.address), ['AA:BB', 'CC:DD']);
  });

  test('stopScan cancels the subscription and flips isScanning off', () async {
    final notifier = container.read(scanNotifierProvider.notifier);
    notifier.startScan();
    expect(container.read(scanNotifierProvider).isScanning, isTrue);

    await notifier.stopScan();

    expect(container.read(scanNotifierProvider).isScanning, isFalse);
  });

  test('stream error sets errorMessage and stops scanning', () async {
    container.read(scanNotifierProvider.notifier).startScan();

    controller.addError(Exception('BT_UNAVAILABLE'));
    await Future<void>.delayed(Duration.zero);

    final state = container.read(scanNotifierProvider);
    expect(state.isScanning, isFalse);
    expect(state.errorMessage, contains('BT_UNAVAILABLE'));
  });
}
