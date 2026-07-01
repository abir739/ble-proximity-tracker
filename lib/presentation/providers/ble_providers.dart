import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/datasources/ble_channel_data_source.dart';
import '../../data/repositories/ble_repository_impl.dart';
import '../../domain/entities/ble_device.dart';
import '../../domain/repositories/ble_repository.dart';
import '../../domain/usecases/scan_devices.dart';

final bleChannelDataSourceProvider = Provider<BleChannelDataSource>((ref) {
  return BleChannelDataSource();
});

final bleRepositoryProvider = Provider<BleRepository>((ref) {
  return BleRepositoryImpl(ref.watch(bleChannelDataSourceProvider));
});

final scanDevicesUseCaseProvider = Provider<ScanDevices>((ref) {
  return ScanDevices(ref.watch(bleRepositoryProvider));
});

class ScanState {
  const ScanState({
    this.devices = const [],
    this.isScanning = false,
    this.errorMessage,
  });

  final List<BleDevice> devices;
  final bool isScanning;
  final String? errorMessage;

  ScanState copyWith({
    List<BleDevice>? devices,
    bool? isScanning,
    String? errorMessage,
  }) {
    return ScanState(
      devices: devices ?? this.devices,
      isScanning: isScanning ?? this.isScanning,
      errorMessage: errorMessage,
    );
  }
}

// Dedups scan results by MAC address (native side emits one event per
// advertisement, not per unique device) and sorts by RSSI so the strongest
// signal — the nearest device — surfaces at the top of the list.
class ScanNotifier extends Notifier<ScanState> {
  final _devicesByAddress = <String, BleDevice>{};
  StreamSubscription<BleDevice>? _subscription;

  @override
  ScanState build() {
    ref.onDispose(() => _subscription?.cancel());
    return const ScanState();
  }

  void startScan() {
    if (state.isScanning) return;

    _devicesByAddress.clear();
    state = state.copyWith(devices: [], isScanning: true, errorMessage: null);

    final scanDevices = ref.read(scanDevicesUseCaseProvider);
    _subscription = scanDevices().listen(
      _onDeviceFound,
      onError: (Object error, StackTrace _) {
        state = state.copyWith(
          isScanning: false,
          errorMessage: error.toString(),
        );
      },
    );
  }

  Future<void> stopScan() async {
    await _subscription?.cancel();
    _subscription = null;
    state = state.copyWith(isScanning: false);
  }

  void _onDeviceFound(BleDevice device) {
    _devicesByAddress[device.address] = device;
    final sorted = _devicesByAddress.values.toList()
      ..sort((a, b) => b.rssi.compareTo(a.rssi));
    state = state.copyWith(devices: sorted);
  }
}

final scanNotifierProvider = NotifierProvider<ScanNotifier, ScanState>(
  ScanNotifier.new,
);
