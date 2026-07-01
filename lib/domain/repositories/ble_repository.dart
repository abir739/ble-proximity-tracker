import '../entities/ble_device.dart';

abstract class BleRepository {
  Future<bool> isBluetoothEnabled();

  Future<bool> isScanning();

  Future<void> stopScan();

  // Subscribing starts the native scan; cancelling stops it.
  Stream<BleDevice> scanDevices();
}
