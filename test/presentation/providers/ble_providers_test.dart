import 'dart:async';

import 'package:ble_tracker/data/services/notification_service.dart';
import 'package:flutter/services.dart';
import 'package:ble_tracker/domain/entities/alert_settings.dart';
import 'package:ble_tracker/domain/entities/ble_device.dart';
import 'package:ble_tracker/domain/repositories/ble_repository.dart';
import 'package:ble_tracker/domain/usecases/scan_devices.dart';
import 'package:ble_tracker/presentation/providers/ble_providers.dart';
import 'package:ble_tracker/presentation/providers/settings_providers.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockBleRepository extends Mock implements BleRepository {}

class _FakeNotificationService extends NotificationService {
  _FakeNotificationService() : super(FlutterLocalNotificationsPlugin());

  final List<String> alerts = [];

  @override
  Future<void> showOutOfRangeAlert(String deviceName) async {
    alerts.add(deviceName);
  }
}

void main() {
  group('scanning', () {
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

    test('a BT_DISABLED platform error sets bluetoothDisabled instead of a generic error', () async {
      container.read(scanNotifierProvider.notifier).startScan();

      controller.addError(
        PlatformException(code: 'BT_DISABLED', message: 'Bluetooth was turned off'),
      );
      await Future<void>.delayed(Duration.zero);

      final state = container.read(scanNotifierProvider);
      expect(state.isScanning, isFalse);
      expect(state.bluetoothDisabled, isTrue);
      expect(state.errorMessage, isNull);
    });
  });

  group('tracking', () {
    late _MockBleRepository repository;
    late StreamController<BleDevice> controller;
    late ProviderContainer container;
    late _FakeNotificationService notificationService;
    late DateTime fakeNow;

    setUp(() async {
      repository = _MockBleRepository();
      controller = StreamController<BleDevice>.broadcast();
      when(() => repository.scanDevices()).thenAnswer((_) => controller.stream);

      notificationService = _FakeNotificationService();
      fakeNow = DateTime(2026, 1, 1, 12, 0, 0);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          scanDevicesUseCaseProvider.overrideWith(
            (ref) => ScanDevices(repository),
          ),
          notificationServiceProvider.overrideWith((ref) => notificationService),
          scanNotifierProvider.overrideWith(
            () => ScanNotifier(clock: () => fakeNow),
          ),
        ],
      );
    });

    tearDown(() {
      container.dispose();
      controller.close();
    });

    test('trackDevice computes distance immediately for an already-seen device', () async {
      container.read(scanNotifierProvider.notifier).startScan();
      controller.add(const BleDevice(name: 'Earbuds', address: 'AA:BB', rssi: -59));
      await Future<void>.delayed(Duration.zero);

      container.read(scanNotifierProvider.notifier).trackDevice('AA:BB');

      final state = container.read(scanNotifierProvider);
      expect(state.trackedAddress, 'AA:BB');
      expect(state.trackedDistanceMeters, closeTo(1.0, 0.01));
      expect(state.isTrackedOutOfRange, isFalse);
    });

    test('untrackDevice clears tracking state', () async {
      final notifier = container.read(scanNotifierProvider.notifier);
      notifier.startScan();
      controller.add(const BleDevice(name: 'Earbuds', address: 'AA:BB', rssi: -59));
      await Future<void>.delayed(Duration.zero);
      notifier.trackDevice('AA:BB');

      notifier.untrackDevice();

      final state = container.read(scanNotifierProvider);
      expect(state.trackedAddress, isNull);
      expect(state.trackedDistanceMeters, isNull);
    });

    test('records when each device was last seen, updating on every advertisement', () async {
      final notifier = container.read(scanNotifierProvider.notifier);
      notifier.startScan();
      final firstSeen = fakeNow;
      controller.add(const BleDevice(name: 'Earbuds', address: 'AA:BB', rssi: -59));
      await Future<void>.delayed(Duration.zero);
      expect(container.read(scanNotifierProvider).lastSeen['AA:BB'], firstSeen);

      fakeNow = fakeNow.add(const Duration(seconds: 3));
      controller.add(const BleDevice(name: 'Watch', address: 'CC:DD', rssi: -70));
      await Future<void>.delayed(Duration.zero);

      final lastSeen = container.read(scanNotifierProvider).lastSeen;
      // A different device advertising must not refresh AA:BB's timestamp.
      expect(lastSeen['AA:BB'], firstSeen);
      expect(lastSeen['CC:DD'], fakeNow);
    });

    test('lastSeen survives track/untrack and is cleared by a new scan', () async {
      final notifier = container.read(scanNotifierProvider.notifier);
      notifier.startScan();
      controller.add(const BleDevice(name: 'Earbuds', address: 'AA:BB', rssi: -59));
      await Future<void>.delayed(Duration.zero);

      notifier.trackDevice('AA:BB');
      expect(container.read(scanNotifierProvider).lastSeen, contains('AA:BB'));
      notifier.untrackDevice();
      expect(container.read(scanNotifierProvider).lastSeen, contains('AA:BB'));

      await notifier.stopScan();
      notifier.startScan();
      expect(container.read(scanNotifierProvider).lastSeen, isEmpty);
    });

    test('alerts once a tracked device stays beyond the threshold for the sustain duration', () async {
      final notifier = container.read(scanNotifierProvider.notifier);
      notifier.startScan();
      controller.add(const BleDevice(name: 'Earbuds', address: 'AA:BB', rssi: -59));
      await Future<void>.delayed(Duration.zero);
      notifier.trackDevice('AA:BB');

      // Weak signal (~30m away) but not sustained long enough yet.
      controller.add(const BleDevice(name: 'Earbuds', address: 'AA:BB', rssi: -95));
      await Future<void>.delayed(Duration.zero);
      expect(container.read(scanNotifierProvider).isTrackedOutOfRange, isTrue);
      expect(notificationService.alerts, isEmpty);

      fakeNow = fakeNow.add(AlertSettings.defaults.sustainDuration);
      controller.add(const BleDevice(name: 'Earbuds', address: 'AA:BB', rssi: -95));
      await Future<void>.delayed(Duration.zero);

      expect(notificationService.alerts, ['Earbuds']);
    });

    test('a reading back within threshold clears the out-of-range flag', () async {
      final notifier = container.read(scanNotifierProvider.notifier);
      notifier.startScan();
      controller.add(const BleDevice(name: 'Earbuds', address: 'AA:BB', rssi: -59));
      await Future<void>.delayed(Duration.zero);
      notifier.trackDevice('AA:BB');

      controller.add(const BleDevice(name: 'Earbuds', address: 'AA:BB', rssi: -95));
      await Future<void>.delayed(Duration.zero);
      expect(container.read(scanNotifierProvider).isTrackedOutOfRange, isTrue);

      controller.add(const BleDevice(name: 'Earbuds', address: 'AA:BB', rssi: -59));
      await Future<void>.delayed(Duration.zero);
      expect(container.read(scanNotifierProvider).isTrackedOutOfRange, isFalse);
    });
  });
}
