import 'dart:async';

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

  test('ring success updates ringStatus to success', () async {
    when(() => repository.ringDevice()).thenAnswer((_) async => RingResult.success);

    await container.read(deviceDetailNotifierProvider.notifier).ring();

    expect(container.read(deviceDetailNotifierProvider).ringStatus, RingStatus.success);
  });

  test('ring unsupported updates ringStatus to unsupported, not an error', () async {
    when(() => repository.ringDevice()).thenAnswer((_) async => RingResult.unsupported);

    await container.read(deviceDetailNotifierProvider.notifier).ring();

    expect(container.read(deviceDetailNotifierProvider).ringStatus, RingStatus.unsupported);
  });

  test('ring failure updates ringStatus to failed', () async {
    when(() => repository.ringDevice()).thenAnswer((_) async => RingResult.failed);

    await container.read(deviceDetailNotifierProvider.notifier).ring();

    expect(container.read(deviceDetailNotifierProvider).ringStatus, RingStatus.failed);
  });

  test('a thrown exception during ring sets ringStatus to failed rather than crashing', () async {
    when(() => repository.ringDevice()).thenThrow(Exception('NOT_CONNECTED'));

    await container.read(deviceDetailNotifierProvider.notifier).ring();

    expect(container.read(deviceDetailNotifierProvider).ringStatus, RingStatus.failed);
  });

  test('ringStatus starts idle and flips to ringing while in flight', () async {
    final completer = Completer<RingResult>();
    when(() => repository.ringDevice()).thenAnswer((_) => completer.future);

    expect(container.read(deviceDetailNotifierProvider).ringStatus, RingStatus.idle);

    final future = container.read(deviceDetailNotifierProvider.notifier).ring();
    expect(container.read(deviceDetailNotifierProvider).ringStatus, RingStatus.ringing);

    completer.complete(RingResult.success);
    await future;
    expect(container.read(deviceDetailNotifierProvider).ringStatus, RingStatus.success);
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
