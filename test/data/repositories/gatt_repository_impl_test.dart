import 'package:ble_tracker/data/datasources/ble_channel_data_source.dart';
import 'package:ble_tracker/data/repositories/gatt_repository_impl.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockBleChannelDataSource extends Mock implements BleChannelDataSource {}

void main() {
  late _MockBleChannelDataSource dataSource;
  late GattRepositoryImpl repository;

  setUp(() {
    dataSource = _MockBleChannelDataSource();
    repository = GattRepositoryImpl(dataSource);
  });

  test('discoverServices delegates to the data source', () async {
    when(() => dataSource.connectAndDiscoverServices('AA:BB'))
        .thenAnswer((_) async => ['1802', '180f']);

    final result = await repository.discoverServices('AA:BB');

    expect(result, ['1802', '180f']);
    verify(() => dataSource.connectAndDiscoverServices('AA:BB')).called(1);
  });

  test('disconnect delegates to the data source', () async {
    when(() => dataSource.disconnectGatt()).thenAnswer((_) async {});

    await repository.disconnect();

    verify(() => dataSource.disconnectGatt()).called(1);
  });
}
