import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/ble_device.dart';
import '../formatting/proximity.dart';
import '../formatting/signal_format.dart';
import '../providers/ble_providers.dart';
import '../providers/settings_providers.dart';
import '../theme/app_theme.dart';
import '../widgets/signal_bars.dart';
import 'device_detail_screen.dart';

Color proximityColorOf(ProximityLevel level) => switch (level) {
      ProximityLevel.veryClose || ProximityLevel.near => AppColors.strong,
      ProximityLevel.nearby => AppColors.fair,
      ProximityLevel.far => AppColors.weak,
      ProximityLevel.lost => AppColors.textMuted,
    };

// Full-screen "hot / cold" finder for one device: a big live distance, a
// proximity level, a pulse that speeds up as you get closer, and a trend
// built from the last few readings.
class FinderScreen extends ConsumerStatefulWidget {
  const FinderScreen(this.device, {super.key});

  // Snapshot from the list; live values are read from scan state by address.
  final BleDevice device;

  @override
  ConsumerState<FinderScreen> createState() => _FinderScreenState();
}

class _FinderScreenState extends ConsumerState<FinderScreen> {
  // Enough readings for a stable trend without lagging far behind reality.
  static const _maxSamples = 12;

  final _samples = <double>[];
  Timer? _ticker;

  String get _address => widget.device.address;

  @override
  void initState() {
    super.initState();
    // A device can go quiet without any new scan event arriving, so a
    // 1-second tick re-checks staleness to flip the view to "Lost" on time.
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      // The finder is meaningless without live readings, so opening it
      // resumes a paused scan.
      final scanState = ref.read(scanNotifierProvider);
      if (!scanState.isScanning && !scanState.bluetoothDisabled) {
        ref.read(scanNotifierProvider.notifier).startScan();
      }
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _recordSample(BleDevice device) {
    _samples.add(ref.read(estimateDistanceProvider)(device.rssi));
    if (_samples.length > _maxSamples) _samples.removeAt(0);
  }

  @override
  Widget build(BuildContext context) {
    // Fires once per advertisement from THIS device (its lastSeen timestamp
    // changes), not on every other device's update — so each sample is a
    // genuinely new reading.
    ref.listen<DateTime?>(
      scanNotifierProvider.select((s) => s.lastSeen[_address]),
      (previous, next) {
        if (next == null || next == previous) return;
        final device = _findDevice(ref.read(scanNotifierProvider));
        if (device != null) _recordSample(device);
      },
    );

    final scanState = ref.watch(scanNotifierProvider);
    final device = _findDevice(scanState) ?? widget.device;
    final lastSeen = scanState.lastSeen[_address];
    final isStale = lastSeen == null ||
        DateTime.now().difference(lastSeen) > ScanNotifier.outOfRangeStaleTimeout;

    final distance = isStale
        ? double.infinity
        : ref.watch(estimateDistanceProvider)(device.rssi);
    final level = proximityOf(distance);
    final trend = isStale ? DistanceTrend.unknown : trendOf(_samples);
    final color = proximityColorOf(level);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          device.displayName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            children: [
              Text(
                device.address,
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textMuted,
                  fontFamily: 'monospace',
                ),
              ),
              Expanded(
                child: Center(
                  child: _ProximityPulse(
                    level: level,
                    color: color,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          formatDistance(distance),
                          style: textTheme.displaySmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          proximityLabel(level).toUpperCase(),
                          style: textTheme.labelLarge?.copyWith(
                            color: color,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              _TrendRow(trend: trend, isLost: level == ProximityLevel.lost),
              const SizedBox(height: 12),
              _SignalRow(rssi: device.rssi, isStale: isStale),
              const SizedBox(height: 20),
              _TrackingSwitch(address: _address, isTracked: scanState.trackedAddress == _address),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.bluetooth_connected),
                  label: const Text('Connect & inspect'),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => DeviceDetailScreen(device),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  BleDevice? _findDevice(ScanState state) {
    for (final d in state.devices) {
      if (d.address == _address) return d;
    }
    return null;
  }
}

// Concentric rings pulsing outward around the distance read-out. Closer
// means bigger rings and a faster beat — the "getting warmer" cue — and a
// lost device stops pulsing entirely.
class _ProximityPulse extends StatefulWidget {
  const _ProximityPulse({
    required this.level,
    required this.color,
    required this.child,
  });

  final ProximityLevel level;
  final Color color;
  final Widget child;

  @override
  State<_ProximityPulse> createState() => _ProximityPulseState();
}

class _ProximityPulseState extends State<_ProximityPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this);

  static const _ringOffsets = [0.0, 0.33, 0.66];

  @override
  void initState() {
    super.initState();
    _applyLevel();
  }

  @override
  void didUpdateWidget(_ProximityPulse oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.level != widget.level) _applyLevel();
  }

  void _applyLevel() {
    final period = _periodFor(widget.level);
    if (period == null) {
      _controller.stop();
      return;
    }
    _controller.duration = period;
    _controller.repeat();
  }

  Duration? _periodFor(ProximityLevel level) => switch (level) {
        ProximityLevel.veryClose => const Duration(milliseconds: 800),
        ProximityLevel.near => const Duration(milliseconds: 1200),
        ProximityLevel.nearby => const Duration(milliseconds: 1800),
        ProximityLevel.far => const Duration(milliseconds: 2600),
        ProximityLevel.lost => null,
      };

  double _scaleFor(ProximityLevel level) => switch (level) {
        ProximityLevel.veryClose => 1.0,
        ProximityLevel.near => 0.88,
        ProximityLevel.nearby => 0.76,
        ProximityLevel.far => 0.64,
        ProximityLevel.lost => 0.6,
      };

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxSize = constraints.biggest.shortestSide.clamp(160.0, 320.0);
        final size = maxSize * _scaleFor(widget.level);
        final core = size * 0.62;

        return AnimatedContainer(
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOut,
          width: size,
          height: size,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) => Stack(
              alignment: Alignment.center,
              children: [
                if (widget.level != ProximityLevel.lost)
                  for (final offset in _ringOffsets)
                    _ring(size, core, (_controller.value + offset) % 1.0),
                Container(
                  width: core,
                  height: core,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.surface,
                    border: Border.all(
                      color: widget.color.withValues(alpha: 0.6),
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: widget.color.withValues(alpha: 0.25),
                        blurRadius: 32,
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: child,
                    ),
                  ),
                ),
              ],
            ),
            child: widget.child,
          ),
        );
      },
    );
  }

  Widget _ring(double size, double core, double t) {
    final diameter = core + (size - core) * t;
    return Opacity(
      opacity: (1 - t) * 0.8,
      child: Container(
        width: diameter,
        height: diameter,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: widget.color, width: 2),
        ),
      ),
    );
  }
}

class _TrendRow extends StatelessWidget {
  const _TrendRow({required this.trend, required this.isLost});

  final DistanceTrend trend;
  final bool isLost;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (trend) {
      DistanceTrend.closer => (Icons.local_fire_department, AppColors.strong),
      DistanceTrend.away => (Icons.ac_unit, AppColors.weak),
      DistanceTrend.steady => (Icons.horizontal_rule, AppColors.textMuted),
      DistanceTrend.unknown => (Icons.more_horiz, AppColors.textMuted),
    };
    final label = isLost
        ? 'No signal for a few seconds — keep looking'
        : trendLabel(trend);

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(isLost ? Icons.search : icon, color: color, size: 22),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            label,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: isLost ? AppColors.textMuted : AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ),
      ],
    );
  }
}

class _SignalRow extends StatelessWidget {
  const _SignalRow({required this.rssi, required this.isStale});

  final int rssi;
  final bool isStale;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: isStale ? 0.4 : 1,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SignalBars(rssi: rssi, height: 16),
          const SizedBox(width: 10),
          Text(
            isStale ? 'Last signal $rssi dBm' : '$rssi dBm',
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

class _TrackingSwitch extends ConsumerWidget {
  const _TrackingSwitch({required this.address, required this.isTracked});

  final String address;
  final bool isTracked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(alertSettingsProvider);
    final subtitle = 'Notify me if it stays beyond '
        '${settings.thresholdMeters.toStringAsFixed(0)} m for '
        '${settings.sustainDuration.inSeconds} s';

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isTracked ? AppColors.accent : AppColors.outline,
        ),
      ),
      child: SwitchListTile(
        value: isTracked,
        onChanged: (on) {
          final notifier = ref.read(scanNotifierProvider.notifier);
          if (on) {
            notifier.trackDevice(address);
          } else {
            notifier.untrackDevice();
          }
        },
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        secondary: Icon(
          isTracked ? Icons.notifications_active : Icons.notifications_none,
          color: isTracked ? AppColors.accent : AppColors.textMuted,
        ),
        title: const Text(
          'Alert me if it leaves',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(color: AppColors.textMuted),
        ),
      ),
    );
  }
}
