import 'package:flutter/services.dart';
import '../../core/platform_channel/ble_channel.dart';

class BleChannelDataSource {
  static const _methodChannel = MethodChannel(BleChannel.name);
  static const _eventChannel = EventChannel(BleChannel.scanResultsName);

  Future<bool> isBluetoothEnabled() async {
    try {
      return await _methodChannel.invokeMethod<bool>('isBluetoothEnabled') ?? false;
    } on PlatformException {
      return false;
    }
  }

  Future<void> stopScan() async {
    try {
      await _methodChannel.invokeMethod('stopScan');
    } on PlatformException {
      // Scan may already be stopped — safe to ignore
    }
  }

  Future<bool> isScanning() async {
    try {
      return await _methodChannel.invokeMethod<bool>('isScanning') ?? false;
    } on PlatformException {
      return false;
    }
  }

  // Subscribing to this stream starts the BLE scan on the native side.
  // Cancelling the subscription stops it automatically.
  Stream<Map<String, dynamic>> get scanResults {
    return _eventChannel
        .receiveBroadcastStream()
        .map((event) => Map<String, dynamic>.from(event as Map));
  }
}
