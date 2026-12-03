import 'package:flutter/services.dart';
import '../../core/platform_channel/ble_channel.dart';

class BleChannelDataSource {
  static const _methodChannel = MethodChannel(BleChannel.name);
  static const _eventChannel = EventChannel(BleChannel.scanResultsName);

  Future<bool> isBluetoothEnabled() async {
    try {
      return await _methodChannel.invokeMethod<bool>('isBluetoothEnabled') ??
          false;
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
    return _eventChannel.receiveBroadcastStream().map(
      (event) => Map<String, dynamic>.from(event as Map),
    );
  }

  // Connection failures are meaningful to the caller (unlike the methods
  // above), so PlatformException is allowed to propagate here.
  Future<List<String>> connectAndDiscoverServices(String address) async {
    final result = await _methodChannel.invokeMethod<List<Object?>>(
      'connectAndDiscoverServices',
      {'address': address},
    );
    return result?.cast<String>() ?? const [];
  }

  // Takes ~12 s: the native side answers when Android's search finishes.
  // PlatformException propagates so the UI can say why a search failed.
  Future<List<Map<String, dynamic>>> discoverClassicDevices() async {
    final result = await _methodChannel.invokeMethod<List<Object?>>(
      'discoverClassicDevices',
    );
    return [
      for (final item in result ?? const [])
        Map<String, dynamic>.from(item! as Map),
    ];
  }

  Future<void> disconnectGatt() async {
    try {
      await _methodChannel.invokeMethod('disconnectGatt');
    } on PlatformException {
      // Already disconnected — safe to ignore.
    }
  }

  // Ring's domain-level outcomes (success/unsupported/failed) always come
  // back as a successful map result per the native contract — PlatformException
  // here means a precondition was violated (not connected, already busy).
  Future<Map<String, dynamic>> ringDevice() async {
    final result = await _methodChannel.invokeMethod<Map<Object?, Object?>>(
      'ringDevice',
    );
    return Map<String, dynamic>.from(result ?? const {});
  }
}
