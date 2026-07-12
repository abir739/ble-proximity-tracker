import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/ble_device.dart';
import '../../domain/usecases/lookup_service_name.dart';
import '../providers/gatt_providers.dart';
import '../widgets/radar_pulse.dart';

class DeviceDetailScreen extends ConsumerStatefulWidget {
  const DeviceDetailScreen(this.device, {super.key});

  final BleDevice device;

  @override
  ConsumerState<DeviceDetailScreen> createState() => _DeviceDetailScreenState();
}

class _DeviceDetailScreenState extends ConsumerState<DeviceDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(deviceDetailNotifierProvider.notifier).connect(widget.device.address);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(deviceDetailNotifierProvider);

    return Scaffold(
      appBar: AppBar(title: Text(widget.device.displayName)),
      body: switch (state.status) {
        ConnectionStatus.connecting => Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const RadarPulse(size: 120),
                const SizedBox(height: 8),
                const Text('Connecting…'),
              ],
            ),
          ),
        ConnectionStatus.failed => Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.link_off, size: 64, color: Colors.red),
                  const SizedBox(height: 16),
                  const Text(
                    'Could not connect',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    state.errorMessage ?? 'Unknown error',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ConnectionStatus.connected => Column(
            children: [
              Expanded(
                child: state.services.isEmpty
                    ? const Center(child: Text('No services discovered.'))
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: state.services.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final service = state.services[index];
                          return ListTile(
                            leading: const Icon(Icons.bluetooth),
                            title: Text(service.displayName),
                            subtitle: service.name != null ? Text(service.uuid) : null,
                          );
                        },
                      ),
              ),
              _RingSection(
                supportsRing: state.services
                    .any((s) => s.uuid.toLowerCase() == LookupServiceName.immediateAlertUuid),
                ringStatus: state.ringStatus,
              ),
            ],
          ),
      },
    );
  }
}

class _RingSection extends ConsumerWidget {
  const _RingSection({required this.supportsRing, required this.ringStatus});

  final bool supportsRing;
  final RingStatus ringStatus;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!supportsRing) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Text(
          "This device doesn't support remote alerts.",
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          FilledButton.icon(
            icon: ringStatus == RingStatus.ringing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.notifications_active),
            label: const Text('Ring Device'),
            onPressed: ringStatus == RingStatus.ringing
                ? null
                : () => ref.read(deviceDetailNotifierProvider.notifier).ring(),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (_statusIcon(ringStatus) != null) ...[
                Icon(_statusIcon(ringStatus), color: _statusColor(ringStatus), size: 18),
                const SizedBox(width: 6),
              ],
              Text(switch (ringStatus) {
                RingStatus.idle => '',
                RingStatus.ringing => 'Ringing…',
                RingStatus.success => 'Alert sent.',
                RingStatus.unsupported => "This device doesn't support remote alerts.",
                RingStatus.failed => 'Could not ring this device.',
              }),
            ],
          ),
        ],
      ),
    );
  }

  IconData? _statusIcon(RingStatus status) => switch (status) {
        RingStatus.success => Icons.check_circle,
        RingStatus.failed || RingStatus.unsupported => Icons.info_outline,
        _ => null,
      };

  Color? _statusColor(RingStatus status) => switch (status) {
        RingStatus.success => Colors.green,
        RingStatus.failed || RingStatus.unsupported => Colors.orange,
        _ => null,
      };
}
