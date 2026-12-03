import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/ble_device.dart';
import '../formatting/signal_format.dart';
import '../providers/ble_providers.dart';
import '../theme/app_theme.dart';
import '../widgets/proximity_radar.dart';
import '../widgets/radar_pulse.dart';
import '../widgets/signal_bars.dart';
import 'finder_screen.dart';
import 'settings_screen.dart';

// A device that hasn't advertised within the notifier's stale timeout is
// shown as "Lost" (and dropped from the radar) instead of its last distance.
bool _isStale(DateTime? lastSeen) =>
    lastSeen == null ||
    DateTime.now().difference(lastSeen) > ScanNotifier.outOfRangeStaleTimeout;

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
        title: const Text('Nearby'),
        actions: [
          _ScanToggleButton(isScanning: scanState.isScanning),
          IconButton(
            icon: const Icon(Icons.tune),
            tooltip: 'Alert settings',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            _TrackedDeviceBanner(scanState),
            Expanded(child: _buildBody(scanState)),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(ScanState scanState) {
    if (scanState.bluetoothDisabled) {
      return _EmptyState(
        icon: Icons.bluetooth_disabled,
        iconColor: AppColors.fair,
        title: 'Bluetooth is off',
        message: 'Turn Bluetooth back on to keep scanning for nearby devices.',
        buttonLabel: 'Check again',
        onButtonPressed: () =>
            ref.read(scanNotifierProvider.notifier).startScan(),
      );
    }

    if (scanState.errorMessage != null) {
      return _EmptyState(
        icon: Icons.error_outline,
        iconColor: AppColors.weak,
        title: 'Scan error',
        message: scanState.errorMessage!,
      );
    }

    if (scanState.devices.isEmpty) {
      return _EmptyState(
        icon: Icons.bluetooth_searching,
        iconColor: AppColors.accent,
        title: scanState.isScanning ? 'Scanning…' : 'No devices found',
        message: scanState.isScanning
            ? 'Looking for nearby Bluetooth devices.'
            : 'Move closer to a device, then tap Scan to try again.',
        showRadar: scanState.isScanning,
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 16),
      itemCount: scanState.devices.length + 2,
      itemBuilder: (context, index) {
        if (index == 0) return _RadarSection(scanState);
        if (index == 1) {
          return _ListHeader(
            count: scanState.devices.length,
            isScanning: scanState.isScanning,
          );
        }
        return _DeviceCard(scanState.devices[index - 2]);
      },
    );
  }
}

class _RadarSection extends ConsumerWidget {
  const _RadarSection(this.scanState);

  final ScanState scanState;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final estimateDistance = ref.watch(estimateDistanceProvider);
    final blips = [
      for (final device in scanState.devices)
        RadarBlip(
          address: device.address,
          distanceMeters: _isStale(scanState.lastSeen[device.address])
              ? double.infinity
              : estimateDistance(device.rssi),
          rssi: device.rssi,
          isTracked: device.address == scanState.trackedAddress,
        ),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Column(
        children: [
          ProximityRadar(blips: blips, isScanning: scanState.isScanning),
          const SizedBox(height: 8),
          Text(
            "Distance from you · direction isn't measurable over BLE",
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .labelSmall
                ?.copyWith(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

class _ScanToggleButton extends ConsumerWidget {
  const _ScanToggleButton({required this.isScanning});

  final bool isScanning;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return TextButton.icon(
      icon: Icon(isScanning ? Icons.pause_rounded : Icons.play_arrow_rounded),
      label: Text(isScanning ? 'Pause' : 'Scan'),
      onPressed: () {
        final notifier = ref.read(scanNotifierProvider.notifier);
        if (isScanning) {
          notifier.stopScan();
        } else {
          notifier.startScan();
        }
      },
    );
  }
}

class _ListHeader extends StatelessWidget {
  const _ListHeader({required this.count, required this.isScanning});

  final int count;
  final bool isScanning;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context)
        .textTheme
        .bodySmall
        ?.copyWith(color: AppColors.textMuted);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 6),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isScanning ? AppColors.strong : AppColors.textMuted,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '$count ${count == 1 ? 'device' : 'devices'}'
            '${isScanning ? ' · live' : ' · paused'}',
            style: muted?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Tap a device to find it',
              style: muted,
              textAlign: TextAlign.end,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _DeviceCard extends ConsumerWidget {
  const _DeviceCard(this.device);

  final BleDevice device;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trackedAddress =
        ref.watch(scanNotifierProvider.select((s) => s.trackedAddress));
    final isTracked = device.address == trackedAddress;
    final lastSeen =
        ref.watch(scanNotifierProvider.select((s) => s.lastSeen[device.address]));
    final isStale = _isStale(lastSeen);
    final distance = isStale
        ? double.infinity
        : ref.watch(estimateDistanceProvider)(device.rssi);
    final textTheme = Theme.of(context).textTheme;

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: isTracked ? AppColors.accent : AppColors.outline,
          width: isTracked ? 1.5 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        // The whole card is the tap target — a small icon-only target is
        // fragile to hit, both for users and for automated UI testing.
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => FinderScreen(device)),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.surfaceHigh,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: SignalBars(rssi: device.rssi),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            device.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        if (isTracked) ...[
                          const SizedBox(width: 8),
                          const _Pill(label: 'TRACKING'),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      device.address,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textMuted,
                        fontFamily: 'monospace',
                        letterSpacing: 0.2,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _DistanceChip(
                distance: distance,
                color: isStale ? AppColors.textMuted : signalColorOf(device.rssi),
              ),
                  const SizedBox(height: 4),
                  Text(
                    '${device.rssi} dBm',
                    style: textTheme.labelSmall
                        ?.copyWith(color: AppColors.textMuted),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DistanceChip extends StatelessWidget {
  const _DistanceChip({required this.distance, required this.color});

  final double distance;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        formatDistance(distance),
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 13,
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, this.color = AppColors.accent});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.8,
        ),
      ),
    );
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
        .displayName;
    final distance = scanState.trackedDistanceMeters;
    final isOutOfRange = scanState.isTrackedOutOfRange;
    final color = isOutOfRange ? AppColors.weak : AppColors.strong;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [color.withValues(alpha: 0.18), AppColors.surface],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: 0.18),
            ),
            child: Icon(
              isOutOfRange ? Icons.gps_off : Icons.gps_fixed,
              color: color,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Pill(
                  label: isOutOfRange ? 'OUT OF RANGE' : 'TRACKING · IN RANGE',
                  color: color,
                ),
                const SizedBox(height: 6),
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          Text(
            distance == null ? '…' : formatDistance(distance),
            style: textTheme.headlineSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w800,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, color: AppColors.textMuted),
            tooltip: 'Stop tracking',
            onPressed: () =>
                ref.read(scanNotifierProvider.notifier).untrackDevice(),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.message,
    this.showRadar = false,
    this.buttonLabel,
    this.onButtonPressed,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String message;
  final bool showRadar;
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
            if (showRadar)
              RadarPulse(color: iconColor, size: 180)
            else
              Container(
                width: 112,
                height: 112,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: iconColor.withValues(alpha: 0.12),
                ),
                child: Icon(icon, size: 52, color: iconColor),
              ),
            const SizedBox(height: 24),
            Text(
              title,
              style: theme.textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            Text(
              message,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: AppColors.textMuted, height: 1.4),
              textAlign: TextAlign.center,
            ),
            if (buttonLabel != null) ...[
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: onButtonPressed,
                  child: Text(buttonLabel!),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
