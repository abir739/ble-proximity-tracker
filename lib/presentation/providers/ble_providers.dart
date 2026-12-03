import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/datasources/ble_channel_data_source.dart';
import '../../data/repositories/ble_repository_impl.dart';
import '../../data/services/notification_service.dart';
import '../../domain/entities/ble_device.dart';
import '../../domain/repositories/ble_repository.dart';
import '../../domain/usecases/estimate_distance.dart';
import '../../domain/usecases/out_of_range_detector.dart';
import '../../domain/usecases/scan_devices.dart';
import 'settings_providers.dart';

final bleChannelDataSourceProvider = Provider<BleChannelDataSource>((ref) {
  return BleChannelDataSource();
});

final bleRepositoryProvider = Provider<BleRepository>((ref) {
  return BleRepositoryImpl(ref.watch(bleChannelDataSourceProvider));
});

final scanDevicesUseCaseProvider = Provider<ScanDevices>((ref) {
  return ScanDevices(ref.watch(bleRepositoryProvider));
});

final estimateDistanceProvider = Provider<EstimateDistance>((ref) {
  return const EstimateDistance();
});

final flutterLocalNotificationsPluginProvider =
    Provider<FlutterLocalNotificationsPlugin>((ref) {
  return FlutterLocalNotificationsPlugin();
});

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService(ref.watch(flutterLocalNotificationsPluginProvider));
});

class ScanState {
  const ScanState({
    this.devices = const [],
    this.isScanning = false,
    this.errorMessage,
    this.bluetoothDisabled = false,
    this.trackedAddress,
    this.trackedDistanceMeters,
    this.isTrackedOutOfRange = false,
    this.lastSeen = const {},
  });

  final List<BleDevice> devices;
  final bool isScanning;
  final String? errorMessage;
  // Set when the scan stream reports Bluetooth is off/was turned off, so
  // the UI can show a friendly "enable Bluetooth" prompt instead of a
  // generic error screen.
  final bool bluetoothDisabled;
  final String? trackedAddress;
  final double? trackedDistanceMeters;
  final bool isTrackedOutOfRange;
  // When each device last advertised, by address. Lets the UI show "Lost"
  // for any device that goes quiet — not just the tracked one — and gives
  // the finder view a per-device "new reading arrived" signal.
  final Map<String, DateTime> lastSeen;

  ScanState copyWith({
    List<BleDevice>? devices,
    bool? isScanning,
    String? errorMessage,
    bool? bluetoothDisabled,
    String? trackedAddress,
    double? trackedDistanceMeters,
    bool? isTrackedOutOfRange,
    Map<String, DateTime>? lastSeen,
  }) {
    return ScanState(
      devices: devices ?? this.devices,
      isScanning: isScanning ?? this.isScanning,
      errorMessage: errorMessage,
      bluetoothDisabled: bluetoothDisabled ?? false,
      trackedAddress: trackedAddress ?? this.trackedAddress,
      trackedDistanceMeters: trackedDistanceMeters ?? this.trackedDistanceMeters,
      isTrackedOutOfRange: isTrackedOutOfRange ?? this.isTrackedOutOfRange,
      lastSeen: lastSeen ?? this.lastSeen,
    );
  }
}

// Dedups scan results by MAC address (native side emits one event per
// advertisement, not per unique device) and sorts by RSSI so the strongest
// signal — the nearest device — surfaces at the top of the list. Also
// tracks a single selected device's estimated distance and raises a local
// notification once it has been beyond the threshold for a sustained period.
class ScanNotifier extends Notifier<ScanState> {
  // clock is overridable in tests so sustained-threshold logic can be
  // verified without a real 10-second wait.
  ScanNotifier({DateTime Function() clock = DateTime.now}) : _clock = clock;

  // A tracked device that hasn't advertised in this long is treated as
  // having infinite distance — it may have gone out of range entirely
  // rather than just returning a weak reading.
  static const outOfRangeStaleTimeout = Duration(seconds: 5);
  static const _stalenessCheckInterval = Duration(seconds: 1);

  final DateTime Function() _clock;
  final _devicesByAddress = <String, BleDevice>{};
  final _lastSeen = <String, DateTime>{};
  StreamSubscription<BleDevice>? _subscription;
  Timer? _stalenessTimer;
  OutOfRangeDetector? _detector;
  DateTime? _trackedLastSeenAt;
  late EstimateDistance _estimateDistance;
  late NotificationService _notificationService;

  @override
  ScanState build() {
    _estimateDistance = ref.watch(estimateDistanceProvider);
    _notificationService = ref.watch(notificationServiceProvider);
    ref.onDispose(() {
      _subscription?.cancel();
      _stalenessTimer?.cancel();
    });
    return const ScanState();
  }

  void startScan() {
    if (state.isScanning) return;

    _devicesByAddress.clear();
    _lastSeen.clear();
    state = state.copyWith(
      devices: [],
      lastSeen: const {},
      isScanning: true,
      errorMessage: null,
    );

    final scanDevices = ref.read(scanDevicesUseCaseProvider);
    _subscription = scanDevices().listen(
      _onDeviceFound,
      onError: (Object error, StackTrace _) {
        final isBluetoothError = error is PlatformException &&
            (error.code == 'BT_DISABLED' || error.code == 'BT_UNAVAILABLE');
        state = state.copyWith(
          isScanning: false,
          bluetoothDisabled: isBluetoothError,
          errorMessage: isBluetoothError ? null : error.toString(),
        );
      },
    );

    if (state.trackedAddress != null) {
      _trackedLastSeenAt = null;
      _stalenessTimer = Timer.periodic(
        _stalenessCheckInterval,
        (_) => _checkTrackedStaleness(),
      );
    }
  }

  Future<void> stopScan() async {
    await _subscription?.cancel();
    _subscription = null;
    _stalenessTimer?.cancel();
    _stalenessTimer = null;
    state = state.copyWith(isScanning: false);
  }

  void trackDevice(String address) {
    _stalenessTimer?.cancel();
    final settings = ref.read(alertSettingsProvider);
    _detector = OutOfRangeDetector(
      thresholdMeters: settings.thresholdMeters,
      sustainDuration: settings.sustainDuration,
      now: _clock,
    );

    final knownDevice = _devicesByAddress[address];
    _trackedLastSeenAt = knownDevice != null ? _clock() : null;

    state = ScanState(
      devices: state.devices,
      isScanning: state.isScanning,
      errorMessage: state.errorMessage,
      trackedAddress: address,
      trackedDistanceMeters:
          knownDevice != null ? _estimateDistance(knownDevice.rssi) : null,
      isTrackedOutOfRange: false,
      lastSeen: state.lastSeen,
    );

    if (state.isScanning) {
      _stalenessTimer = Timer.periodic(
        _stalenessCheckInterval,
        (_) => _checkTrackedStaleness(),
      );
    }
  }

  void untrackDevice() {
    _stalenessTimer?.cancel();
    _stalenessTimer = null;
    _detector = null;
    state = ScanState(
      devices: state.devices,
      isScanning: state.isScanning,
      errorMessage: state.errorMessage,
      trackedAddress: null,
      trackedDistanceMeters: null,
      isTrackedOutOfRange: false,
      lastSeen: state.lastSeen,
    );
  }

  void _onDeviceFound(BleDevice device) {
    final now = _clock();
    _devicesByAddress[device.address] = device;
    _lastSeen[device.address] = now;
    final sorted = _devicesByAddress.values.toList()
      ..sort((a, b) => b.rssi.compareTo(a.rssi));
    state = state.copyWith(
      devices: sorted,
      lastSeen: Map.unmodifiable(_lastSeen),
    );

    if (device.address == state.trackedAddress) {
      _trackedLastSeenAt = now;
      _evaluateTrackedDistance(_estimateDistance(device.rssi));
    }
  }

  void _checkTrackedStaleness() {
    final trackedAddress = state.trackedAddress;
    if (trackedAddress == null) return;

    final lastSeen = _trackedLastSeenAt;
    final isStale = lastSeen == null ||
        _clock().difference(lastSeen) > outOfRangeStaleTimeout;

    if (isStale) {
      _evaluateTrackedDistance(double.infinity);
    }
  }

  void _evaluateTrackedDistance(double distanceMeters) {
    final shouldAlert = _detector?.update(distanceMeters) ?? false;
    final thresholdMeters = ref.read(alertSettingsProvider).thresholdMeters;
    state = state.copyWith(
      trackedDistanceMeters: distanceMeters,
      isTrackedOutOfRange: distanceMeters > thresholdMeters,
    );

    if (shouldAlert) {
      final name = _devicesByAddress[state.trackedAddress]?.name ?? 'Device';
      _notificationService.showOutOfRangeAlert(name);
    }
  }
}

final scanNotifierProvider = NotifierProvider<ScanNotifier, ScanState>(
  ScanNotifier.new,
);
