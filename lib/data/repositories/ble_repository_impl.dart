import '../../domain/entities/ble_device.dart';
import '../../domain/entities/classic_device.dart';
import '../../domain/repositories/ble_repository.dart';
import '../../domain/usecases/classify_device.dart';
import '../datasources/ble_channel_data_source.dart';

class BleRepositoryImpl implements BleRepository {
  BleRepositoryImpl(this._dataSource);

  final BleChannelDataSource _dataSource;

  @override
  Future<bool> isBluetoothEnabled() => _dataSource.isBluetoothEnabled();

  @override
  Future<bool> isScanning() => _dataSource.isScanning();

  @override
  Future<void> stopScan() => _dataSource.stopScan();

  @override
  Stream<BleDevice> scanDevices() {
    return _dataSource.scanResults.map(
      (raw) => BleDevice(
        name: raw['name'] as String,
        address: raw['address'] as String,
        rssi: raw['rssi'] as int,
        manufacturer: raw['manufacturer'] as String?,
        type: classifyDevice(
          appearance: raw['appearance'] as int?,
          serviceUuids:
              (raw['serviceUuids'] as List<Object?>?)
                  ?.whereType<String>()
                  .toList() ??
              const [],
          microsoftData: (raw['microsoftData'] as List<Object?>?)
              ?.whereType<int>()
              .toList(),
        ),
        isPaired: raw['isPaired'] as bool? ?? false,
      ),
    );
  }

  @override
  Future<List<ClassicDevice>> discoverClassicDevices() async {
    final raw = await _dataSource.discoverClassicDevices();
    return [
      for (final item in raw)
        ClassicDevice(
          name: item['name'] as String? ?? 'Unknown',
          address: item['address'] as String,
          rssi: item['rssi'] as int?,
          type: classifyClassicDevice(item['deviceClass'] as int?),
          isPaired: item['isPaired'] as bool? ?? false,
        ),
    ];
  }
}
