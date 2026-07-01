import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/ble_device.dart';
import '../providers/ble_providers.dart';

class ScanScreen extends ConsumerStatefulWidget {
  const ScanScreen({super.key});

  @override
  ConsumerState<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends ConsumerState<ScanScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(scanNotifierProvider.notifier).startScan();
    });
  }

  @override
  Widget build(BuildContext context) {
    final scanState = ref.watch(scanNotifierProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Nearby Devices'),
        actions: [
          IconButton(
            icon: Icon(scanState.isScanning ? Icons.stop : Icons.refresh),
            tooltip: scanState.isScanning ? 'Stop scan' : 'Restart scan',
            onPressed: () {
              final notifier = ref.read(scanNotifierProvider.notifier);
              if (scanState.isScanning) {
                notifier.stopScan();
              } else {
                notifier.startScan();
              }
            },
          ),
        ],
      ),
      body: _buildBody(scanState),
    );
  }

  Widget _buildBody(ScanState scanState) {
    if (scanState.errorMessage != null) {
      return _EmptyState(
        icon: Icons.error_outline,
        iconColor: Colors.red,
        title: 'Scan Error',
        message: scanState.errorMessage!,
      );
    }

    if (scanState.devices.isEmpty) {
      return _EmptyState(
        icon: Icons.bluetooth_searching,
        iconColor: Colors.blue,
        title: scanState.isScanning ? 'Scanning…' : 'No Devices Found',
        message: scanState.isScanning
            ? 'Looking for nearby Bluetooth devices.'
            : 'Move closer to a device or tap refresh to scan again.',
        showSpinner: scanState.isScanning,
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: scanState.devices.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, index) => _DeviceTile(scanState.devices[index]),
    );
  }
}

class _DeviceTile extends StatelessWidget {
  const _DeviceTile(this.device);

  final BleDevice device;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(_signalIcon(device.rssi), color: _signalColor(device.rssi)),
      title: Text(device.name),
      subtitle: Text(device.address),
      trailing: Text(
        '${device.rssi} dBm',
        style: Theme.of(context).textTheme.bodyMedium,
      ),
    );
  }

  IconData _signalIcon(int rssi) {
    if (rssi >= -60) return Icons.signal_cellular_alt;
    if (rssi >= -80) return Icons.signal_cellular_alt_2_bar;
    return Icons.signal_cellular_alt_1_bar;
  }

  Color _signalColor(int rssi) {
    if (rssi >= -60) return Colors.green;
    if (rssi >= -80) return Colors.orange;
    return Colors.red;
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.message,
    this.showSpinner = false,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String message;
  final bool showSpinner;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (showSpinner)
              const Padding(
                padding: EdgeInsets.only(bottom: 24),
                child: CircularProgressIndicator(),
              )
            else
              Icon(icon, size: 80, color: iconColor),
            const SizedBox(height: 16),
            Text(
              title,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
