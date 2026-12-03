import 'dart:async';

import 'package:ble_tracker/domain/entities/classic_device.dart';
import 'package:ble_tracker/domain/repositories/ble_repository.dart';
import 'package:ble_tracker/presentation/providers/ble_providers.dart';
import 'package:ble_tracker/presentation/providers/classic_search_providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockBleRepository extends Mock implements BleRepository {}

void main() {
  late _MockBleRepository repository;
  late ProviderContainer container;

  setUp(() {
    repository = _MockBleRepository();
    container = ProviderContainer(
      overrides: [bleRepositoryProvider.overrideWithValue(repository)],
    );
  });

  tearDown(() => container.dispose());

  ClassicSearchState read() => container.read(classicSearchProvider);
  ClassicSearchNotifier notifier() =>
      container.read(classicSearchProvider.notifier);

  test('starts idle, before any search', () {
    expect(read().isSearching, isFalse);
    expect(read().hasSearched, isFalse);
    expect(read().devices, isEmpty);
  });

  test(
    'is searching while the native search runs, then shows results',
    () async {
      final completer = Completer<List<ClassicDevice>>();
      when(
        () => repository.discoverClassicDevices(),
      ).thenAnswer((_) => completer.future);

      final done = notifier().search();
      expect(read().isSearching, isTrue);

      completer.complete([
        const ClassicDevice(name: 'MDR-ZX330BT', address: 'AA', rssi: -60),
      ]);
      await done;

      expect(read().isSearching, isFalse);
      expect(read().hasSearched, isTrue);
      expect(read().devices.single.name, 'MDR-ZX330BT');
    },
  );

  test('lists paired devices first, then strongest signal first', () async {
    when(() => repository.discoverClassicDevices()).thenAnswer(
      (_) async => [
        const ClassicDevice(name: 'Far', address: 'A', rssi: -90),
        const ClassicDevice(name: 'Near', address: 'B', rssi: -50),
        const ClassicDevice(name: 'NoRssi', address: 'C'),
        const ClassicDevice(
          name: 'Mine',
          address: 'D',
          rssi: -95,
          isPaired: true,
        ),
      ],
    );

    await notifier().search();

    expect(read().devices.map((d) => d.name), [
      'Mine',
      'Near',
      'Far',
      'NoRssi',
    ]);
  });

  test('a second tap while searching does not start another search', () async {
    final completer = Completer<List<ClassicDevice>>();
    when(
      () => repository.discoverClassicDevices(),
    ).thenAnswer((_) => completer.future);

    final first = notifier().search();
    await notifier().search();
    completer.complete(const []);
    await first;

    verify(() => repository.discoverClassicDevices()).called(1);
  });

  test('turns native errors into a friendly message', () async {
    when(
      () => repository.discoverClassicDevices(),
    ).thenThrow(PlatformException(code: 'BT_DISABLED'));

    await notifier().search();

    expect(read().isSearching, isFalse);
    expect(read().errorMessage, 'Turn Bluetooth on to search.');
  });

  test('a failed search keeps the previous results', () async {
    when(() => repository.discoverClassicDevices()).thenAnswer(
      (_) async => [const ClassicDevice(name: 'Speaker', address: 'A')],
    );
    await notifier().search();

    when(
      () => repository.discoverClassicDevices(),
    ).thenThrow(PlatformException(code: 'DISCOVERY_FAILED'));
    await notifier().search();

    expect(read().devices.single.name, 'Speaker');
    expect(read().errorMessage, isNotNull);
  });
}
