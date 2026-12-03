import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/ble_device.dart';
import '../../domain/entities/gatt_service_info.dart';
import '../../domain/usecases/lookup_service_name.dart';
import '../formatting/gatt_format.dart';
import '../formatting/signal_format.dart';
import '../providers/ble_providers.dart';
import '../providers/gatt_providers.dart';
import '../theme/app_theme.dart';
import '../widgets/radar_pulse.dart';
import '../widgets/signal_bars.dart';
import '../widgets/status_view.dart';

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
    WidgetsBinding.instance.addPostFrameCallback((_) => _connect());
  }

  void _connect() => ref
      .read(deviceDetailNotifierProvider.notifier)
      .connect(widget.device.address);

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(deviceDetailNotifierProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Device details')),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            _Header(device: widget.device, status: state.status),
            Expanded(
              child: switch (state.status) {
                ConnectionStatus.connecting => const StatusView(
                    icon: Icons.bluetooth_searching,
                    color: AppColors.accent,
                    visual: RadarPulse(color: AppColors.accent, size: 140),
                    title: 'Connecting…',
                    message: 'Opening a connection and asking the device '
                        'which services it offers. This can take up to 15 s.',
                  ),
                ConnectionStatus.failed => StatusView(
                    icon: Icons.link_off,
                    color: AppColors.weak,
                    title: 'Could not connect',
                    message: friendlyConnectionError(state.errorMessage),
                    buttonLabel: 'Try again',
                    onPressed: _connect,
                  ),
                ConnectionStatus.connected =>
                  _ServiceList(services: state.services),
              },
            ),
            if (state.status == ConnectionStatus.connected)
              _RingSection(
                supportsRing: state.services.any((s) =>
                    s.uuid.toLowerCase() == LookupServiceName.immediateAlertUuid),
                ringStatus: state.ringStatus,
              ),
          ],
        ),
      ),
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header({required this.device, required this.status});

  final BleDevice device;
  final ConnectionStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Live RSSI from the ongoing scan when available, otherwise the value
    // the device had when this screen was opened.
    final live = ref.watch(scanNotifierProvider.select((s) {
      for (final d in s.devices) {
        if (d.address == device.address) return d.rssi;
      }
      return null;
    }));
    final rssi = live ?? device.rssi;
    final distance = ref.watch(estimateDistanceProvider)(rssi);
    final textTheme = Theme.of(context).textTheme;

    final (statusLabel, statusColor) = switch (status) {
      ConnectionStatus.connecting => ('CONNECTING', AppColors.fair),
      ConnectionStatus.connected => ('CONNECTED', AppColors.strong),
      ConnectionStatus.failed => ('NOT CONNECTED', AppColors.weak),
    };

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.outline),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.surfaceHigh,
              borderRadius: BorderRadius.circular(16),
            ),
            child: SignalBars(rssi: rssi, height: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  device.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  device.address,
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textMuted,
                    fontFamily: 'monospace',
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _Tag(label: statusLabel, color: statusColor),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        '${formatDistance(distance)} · $rssi dBm',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall
                            ?.copyWith(color: AppColors.textMuted),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ServiceList extends StatelessWidget {
  const _ServiceList({required this.services});

  final List<GattServiceInfo> services;

  @override
  Widget build(BuildContext context) {
    if (services.isEmpty) {
      return const StatusView(
        icon: Icons.inventory_2_outlined,
        color: AppColors.textMuted,
        title: 'No services',
        message: 'The device connected but did not list any services.',
      );
    }

    final standard = services.where((s) => isStandardUuid(s.uuid)).toList();
    final custom = services.where((s) => !isStandardUuid(s.uuid)).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      children: [
        if (standard.isNotEmpty) ...[
          _SectionTitle(
            title: 'Standard services',
            subtitle: 'Defined by the Bluetooth SIG',
            count: standard.length,
          ),
          for (final s in standard) _ServiceTile(service: s, isStandard: true),
          const SizedBox(height: 12),
        ],
        if (custom.isNotEmpty) ...[
          _SectionTitle(
            title: 'Custom services',
            subtitle: 'Vendor-specific, not publicly documented',
            count: custom.length,
          ),
          for (final s in custom) _ServiceTile(service: s, isStandard: false),
        ],
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.title,
    required this.subtitle,
    required this.count,
  });

  final String title;
  final String subtitle;
  final int count;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                Text(
                  subtitle,
                  style: textTheme.bodySmall
                      ?.copyWith(color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          Text(
            '$count',
            style: textTheme.titleSmall?.copyWith(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

class _ServiceTile extends StatelessWidget {
  const _ServiceTile({required this.service, required this.isStandard});

  final GattServiceInfo service;
  final bool isStandard;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final title = service.name ??
        (isStandard ? 'Standard service' : 'Custom service');

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.outline),
      ),
      child: Row(
        children: [
          Icon(
            _iconFor(service.name),
            color: isStandard ? AppColors.accent : AppColors.textMuted,
            size: 22,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            shortUuid(service.uuid),
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.textMuted,
              fontFamily: 'monospace',
            ),
          ),
        ],
      ),
    );
  }

  IconData _iconFor(String? name) => switch (name) {
        'Battery Service' => Icons.battery_std,
        'Device Information' => Icons.info_outline,
        'Immediate Alert' => Icons.notifications_active_outlined,
        'Generic Access' => Icons.badge_outlined,
        'Generic Attribute' => Icons.account_tree_outlined,
        _ => Icons.widgets_outlined,
      };
}

class _RingSection extends ConsumerWidget {
  const _RingSection({required this.supportsRing, required this.ringStatus});

  final bool supportsRing;
  final RingStatus ringStatus;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.outline),
      ),
      child: supportsRing
          ? Column(
              children: [
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    icon: ringStatus == RingStatus.ringing
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.onAccent,
                            ),
                          )
                        : const Icon(Icons.notifications_active),
                    label: const Text('Ring device'),
                    onPressed: ringStatus == RingStatus.ringing
                        ? null
                        : () => ref
                            .read(deviceDetailNotifierProvider.notifier)
                            .ring(),
                  ),
                ),
                if (_statusText(ringStatus) case final text?) ...[
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _statusIcon(ringStatus),
                        color: _statusColor(ringStatus),
                        size: 18,
                      ),
                      const SizedBox(width: 6),
                      Flexible(child: Text(text)),
                    ],
                  ),
                ],
              ],
            )
          : Row(
              children: [
                const Icon(Icons.notifications_off_outlined,
                    color: AppColors.textMuted),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    "Can't ring this device: it doesn't offer the standard "
                    'Immediate Alert service.',
                    style: textTheme.bodyMedium
                        ?.copyWith(color: AppColors.textMuted),
                  ),
                ),
              ],
            ),
    );
  }

  String? _statusText(RingStatus status) => switch (status) {
        RingStatus.idle => null,
        RingStatus.ringing => 'Sending alert…',
        RingStatus.success => 'Alert sent.',
        RingStatus.unsupported => "This device doesn't support remote alerts.",
        RingStatus.failed => 'Could not ring this device.',
      };

  IconData _statusIcon(RingStatus status) => switch (status) {
        RingStatus.success => Icons.check_circle,
        RingStatus.ringing => Icons.more_horiz,
        _ => Icons.info_outline,
      };

  Color _statusColor(RingStatus status) => switch (status) {
        RingStatus.success => AppColors.strong,
        RingStatus.ringing => AppColors.textMuted,
        _ => AppColors.fair,
      };
}

class _Tag extends StatelessWidget {
  const _Tag({required this.label, required this.color});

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
