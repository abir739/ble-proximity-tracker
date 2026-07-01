import '../entities/ble_device.dart';
import '../repositories/ble_repository.dart';

class ScanDevices {
  ScanDevices(this._repository);

  final BleRepository _repository;

  Stream<BleDevice> call() => _repository.scanDevices();
}
