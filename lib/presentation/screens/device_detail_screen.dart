import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/ble_device.dart';
import '../providers/gatt_providers.dart';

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
      appBar: AppBar(title: Text(widget.device.name)),
      body: switch (state.status) {
        ConnectionStatus.connecting => const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Connecting…'),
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
        ConnectionStatus.connected => state.services.isEmpty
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
      },
    );
  }
}
