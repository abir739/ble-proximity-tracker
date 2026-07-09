import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/gatt_repository_impl.dart';
import '../../domain/entities/gatt_service_info.dart';
import '../../domain/repositories/gatt_repository.dart';
import '../../domain/usecases/lookup_service_name.dart';
import 'ble_providers.dart';

final gattRepositoryProvider = Provider<GattRepository>((ref) {
  return GattRepositoryImpl(ref.watch(bleChannelDataSourceProvider));
});

final lookupServiceNameProvider = Provider<LookupServiceName>((ref) {
  return const LookupServiceName();
});

enum ConnectionStatus { connecting, connected, failed }

enum RingStatus { idle, ringing, success, unsupported, failed }

class DeviceDetailState {
  const DeviceDetailState({
    this.status = ConnectionStatus.connecting,
    this.services = const [],
    this.errorMessage,
    this.ringStatus = RingStatus.idle,
  });

  final ConnectionStatus status;
  final List<GattServiceInfo> services;
  final String? errorMessage;
  final RingStatus ringStatus;

  DeviceDetailState copyWithRingStatus(RingStatus ringStatus) => DeviceDetailState(
        status: status,
        services: services,
        errorMessage: errorMessage,
        ringStatus: ringStatus,
      );
}

// Scoped to a single "device detail" screen visit — autoDispose (on the
// provider below) so the GATT connection is torn down as soon as the screen
// is left, never outliving it.
class DeviceDetailNotifier extends Notifier<DeviceDetailState> {
  late GattRepository _repository;
  late LookupServiceName _lookupServiceName;

  @override
  DeviceDetailState build() {
    _repository = ref.watch(gattRepositoryProvider);
    _lookupServiceName = ref.watch(lookupServiceNameProvider);
    ref.onDispose(() {
      _repository.disconnect();
    });
    return const DeviceDetailState();
  }

  Future<void> connect(String address) async {
    state = const DeviceDetailState();
    try {
      final uuids = await _repository.discoverServices(address);
      final services = uuids
          .map((uuid) => GattServiceInfo(uuid: uuid, name: _lookupServiceName(uuid)))
          .toList();
      state = DeviceDetailState(status: ConnectionStatus.connected, services: services);
    } catch (e) {
      state = DeviceDetailState(status: ConnectionStatus.failed, errorMessage: e.toString());
    }
  }

  Future<void> ring() async {
    state = state.copyWithRingStatus(RingStatus.ringing);
    try {
      final result = await _repository.ringDevice();
      state = state.copyWithRingStatus(switch (result) {
        RingResult.success => RingStatus.success,
        RingResult.unsupported => RingStatus.unsupported,
        RingResult.failed => RingStatus.failed,
      });
    } catch (e) {
      state = state.copyWithRingStatus(RingStatus.failed);
    }
  }
}

final deviceDetailNotifierProvider =
    NotifierProvider.autoDispose<DeviceDetailNotifier, DeviceDetailState>(
  DeviceDetailNotifier.new,
);
