import '../../domain/repositories/gatt_repository.dart';
import '../datasources/ble_channel_data_source.dart';

class GattRepositoryImpl implements GattRepository {
  GattRepositoryImpl(this._dataSource);

  final BleChannelDataSource _dataSource;

  @override
  Future<List<String>> discoverServices(String address) {
    return _dataSource.connectAndDiscoverServices(address);
  }

  @override
  Future<void> disconnect() => _dataSource.disconnectGatt();
}
