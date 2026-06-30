import 'package:flutter/services.dart';
import '../../core/platform_channel/ble_channel.dart';

class BleChannelDataSource {
  static const _channel = MethodChannel(BleChannel.name);

  Future<bool> isBluetoothEnabled() async {
    try {
      return await _channel.invokeMethod<bool>('isBluetoothEnabled') ?? false;
    } on PlatformException {
      return false;
    }
  }
}
