import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/ble_device.dart';
import '../providers/ble_providers.dart';
import '../widgets/radar_pulse.dart';
import 'device_detail_screen.dart';
import 'settings_screen.dart';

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
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Alert settings',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          _TrackedDeviceBanner(scanState),
          Expanded(child: _buildBody(scanState)),
        ],
      ),
    );
  }

  Widget _buildBody(ScanState scanState) {
    if (scanState.bluetoothDisabled) {
      return _EmptyState(
        icon: Icons.bluetooth_disabled,
        iconColor: Colors.orange,
        title: 'Bluetooth is Off',
        message: 'Turn Bluetooth back on to keep scanning for nearby devices.',
        buttonLabel: 'Check Again',
        onButtonPressed: () =>
            ref.read(scanNotifierProvider.notifier).startScan(),
      );
    }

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

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: scanState.devices.length,
      itemBuilder: (context, index) => _DeviceTile(scanState.devices[index]),
    );
  }
}

class _DeviceTile extends ConsumerWidget {
  const _DeviceTile(this.device);

  final BleDevice device;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trackedAddress =
        ref.watch(scanNotifierProvider.select((s) => s.trackedAddress));
    final isTracked = device.address == trackedAddress;
    final estimateDistance = ref.watch(estimateDistanceProvider);
    final distance = estimateDistance(device.rssi);
    final displayName = device.name == 'Unknown' && device.manufacturer != null
        ? '${device.manufacturer} Device'
        : device.name;

    final signalColor = _signalColor(device.rssi);

    return Card(
      color: isTracked
          ? Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.35)
          : null,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: CircleAvatar(
          backgroundColor: signalColor.withValues(alpha: 0.15),
          child: Icon(_signalIcon(device.rssi), color: signalColor),
        ),
        title: Text(displayName, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(device.address),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${device.rssi} dBm · ${distance.toStringAsFixed(1)} m',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(width: 8),
            Icon(
              isTracked ? Icons.star : Icons.star_border,
              color: isTracked ? Colors.amber : null,
            ),
          ],
        ),
        // The whole row is the tap target — a small icon-only target is
        // fragile to hit, both for users and for automated UI testing.
        onTap: () {
          final notifier = ref.read(scanNotifierProvider.notifier);
          if (isTracked) {
            notifier.untrackDevice();
          } else {
            notifier.trackDevice(device.address);
          }
        },
        onLongPress: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => DeviceDetailScreen(device)),
        ),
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

class _TrackedDeviceBanner extends ConsumerWidget {
  const _TrackedDeviceBanner(this.scanState);

  final ScanState scanState;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final address = scanState.trackedAddress;
    if (address == null) return const SizedBox.shrink();

    final name = scanState.devices
        .firstWhere(
          (d) => d.address == address,
          orElse: () => BleDevice(name: 'Device', address: address, rssi: 0),
        )
        .name;
    final distance = scanState.trackedDistanceMeters;
    final isOutOfRange = scanState.isTrackedOutOfRange;
    final color = isOutOfRange ? Colors.red : Colors.green;

    return Card(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      color: color.withValues(alpha: 0.1),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: color.withValues(alpha: 0.2),
              child: Icon(isOutOfRange ? Icons.gps_off : Icons.gps_fixed, color: color),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tracking: $name',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  Text(_distanceLabel(distance)),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close),
              tooltip: 'Stop tracking',
              onPressed: () => ref.read(scanNotifierProvider.notifier).untrackDevice(),
            ),
          ],
        ),
      ),
    );
  }

  String _distanceLabel(double? distance) {
    if (distance == null) return 'Waiting for signal…';
    if (distance.isInfinite) return 'Lost — device not detected';
    return '${distance.toStringAsFixed(1)} m away';
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.message,
    this.showSpinner = false,
    this.buttonLabel,
    this.onButtonPressed,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String message;
  final bool showSpinner;
  final String? buttonLabel;
  final VoidCallback? onButtonPressed;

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
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: RadarPulse(color: iconColor),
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
            if (buttonLabel != null) ...[
              const SizedBox(height: 24),
              FilledButton(
                onPressed: onButtonPressed,
                child: Text(buttonLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
