import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/classic_device.dart';
import 'ble_providers.dart';

class ClassicSearchState {
  const ClassicSearchState({
    this.devices = const [],
    this.isSearching = false,
    this.hasSearched = false,
    this.errorMessage,
  });

  final List<ClassicDevice> devices;
  final bool isSearching;
  // Distinguishes "never searched" from "searched and found nothing".
  final bool hasSearched;
  final String? errorMessage;
}

// Separate from ScanNotifier on purpose: a Classic search is a one-off
// action with its own lifecycle, not part of the live BLE scan.
class ClassicSearchNotifier extends Notifier<ClassicSearchState> {
  @override
  ClassicSearchState build() => const ClassicSearchState();

  Future<void> search() async {
    if (state.isSearching) return;
    state = ClassicSearchState(devices: state.devices, isSearching: true);

    try {
      // Copied before sorting: the repository's list may be unmodifiable.
      final found = [
        ...await ref.read(bleRepositoryProvider).discoverClassicDevices(),
      ];
      // Paired first (you know them), then strongest signal first.
      found.sort((a, b) {
        if (a.isPaired != b.isPaired) return a.isPaired ? -1 : 1;
        return (b.rssi ?? -127).compareTo(a.rssi ?? -127);
      });
      state = ClassicSearchState(devices: found, hasSearched: true);
    } on PlatformException catch (e) {
      state = ClassicSearchState(
        devices: state.devices,
        hasSearched: true,
        errorMessage: _friendlyError(e.code),
      );
    }
  }

  static String _friendlyError(String code) => switch (code) {
    'BT_DISABLED' => 'Turn Bluetooth on to search.',
    'PERMISSION_DENIED' => 'Bluetooth permission is needed to search.',
    'DISCOVERY_IN_PROGRESS' => 'A search is already running.',
    _ => "The search couldn't start. Try again.",
  };
}

final classicSearchProvider =
    NotifierProvider<ClassicSearchNotifier, ClassicSearchState>(
      ClassicSearchNotifier.new,
    );
