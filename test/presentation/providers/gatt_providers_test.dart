import 'package:ble_tracker/domain/repositories/gatt_repository.dart';
import 'package:ble_tracker/presentation/providers/gatt_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockGattRepository extends Mock implements GattRepository {}

void main() {
  late _MockGattRepository repository;
  late ProviderContainer container;

  setUp(() {
    repository = _MockGattRepository();
    // Every test's container gets disposed in tearDown, which triggers the
    // notifier's ref.onDispose -> disconnect() call regardless of the test.
    when(() => repository.disconnect()).thenAnswer((_) async {});
    container = ProviderContainer(
      overrides: [
        gattRepositoryProvider.overrideWithValue(repository),
      ],
    );
  });

  tearDown(() => container.dispose());

  test('connect success maps discovered UUIDs to friendly names where known', () async {
    when(() => repository.discoverServices('AA:BB')).thenAnswer(
      (_) async => ['00001802-0000-1000-8000-00805f9b34fb', '0000ffff-0000-1000-8000-00805f9b34fb'],
    );

    await container.read(deviceDetailNotifierProvider.notifier).connect('AA:BB');

    final state = container.read(deviceDetailNotifierProvider);
    expect(state.status, ConnectionStatus.connected);
    expect(state.services[0].name, 'Immediate Alert');
    expect(state.services[1].name, isNull);
  });

  test('connect failure sets a failed state with the error message', () async {
    when(() => repository.discoverServices('AA:BB'))
        .thenThrow(Exception('CONNECT_FAILED'));

    await container.read(deviceDetailNotifierProvider.notifier).connect('AA:BB');

    final state = container.read(deviceDetailNotifierProvider);
    expect(state.status, ConnectionStatus.failed);
    expect(state.errorMessage, contains('CONNECT_FAILED'));
  });

  test('disposing the notifier disconnects the GATT connection', () async {
    // Dedicated container, disposed manually within the test — avoids a
    // double-dispose against the shared `container` in tearDown.
    final localContainer = ProviderContainer(
      overrides: [gattRepositoryProvider.overrideWithValue(repository)],
    );

    localContainer.read(deviceDetailNotifierProvider.notifier);
    localContainer.dispose();

    verify(() => repository.disconnect()).called(1);
  });
}
