import '../entities/ble_device.dart';
import '../entities/classic_device.dart';

abstract class BleRepository {
  Future<bool> isBluetoothEnabled();

  Future<bool> isScanning();

  Future<void> stopScan();

  // Subscribing starts the native scan; cancelling stops it.
  Stream<BleDevice> scanDevices();

  // One Bluetooth Classic search (~12 s). Completes with every device found.
  Future<List<ClassicDevice>> discoverClassicDevices();
}
