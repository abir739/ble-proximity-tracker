import 'dart:async';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../data/datasources/ble_channel_data_source.dart';

enum _PermissionState {
  checking,
  bluetoothOff,
  permissionDenied,
  permissionPermanentlyDenied,
  ready,
}

class PermissionScreen extends StatefulWidget {
  const PermissionScreen({super.key});

  @override
  State<PermissionScreen> createState() => _PermissionScreenState();
}

class _PermissionScreenState extends State<PermissionScreen> {
  final _dataSource = BleChannelDataSource();
  _PermissionState _state = _PermissionState.checking;
  // Phase 2 test: subscription is held so we can cancel it on dispose
  StreamSubscription<Map<String, dynamic>>? _scanSubscription;

  @override
  void initState() {
    super.initState();
    _checkAll();
  }

  Future<void> _checkAll() async {
    setState(() => _state = _PermissionState.checking);

    final btEnabled = await _dataSource.isBluetoothEnabled();
    if (!btEnabled) {
      setState(() => _state = _PermissionState.bluetoothOff);
      return;
    }

    final statuses = await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.locationWhenInUse,
    ].request();

    final anyPermanentlyDenied =
        statuses.values.any((s) => s.isPermanentlyDenied);
    final allGranted = statuses.values.every((s) => s.isGranted);

    if (allGranted) {
      setState(() => _state = _PermissionState.ready);
    } else if (anyPermanentlyDenied) {
      setState(() => _state = _PermissionState.permissionPermanentlyDenied);
    } else {
      setState(() => _state = _PermissionState.permissionDenied);
    }
  }

  // Phase 2 test hook — replaced by ScanScreen navigation in Phase 3
  void _startScanningTest() {
    _scanSubscription?.cancel();
    _scanSubscription = _dataSource.scanResults.listen(
      (device) => debugPrint(
        '[BLE] ${device["name"]} (${device["address"]})  RSSI: ${device["rssi"]} dBm',
      ),
      onError: (e) => debugPrint('[BLE] Error: $e'),
    );
  }

  @override
  void dispose() {
    _scanSubscription?.cancel();
    super.dispose();
  }

  Future<void> _openSettingsAndRecheck() async {
    await openAppSettings();
    _checkAll();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(child: _buildContent()),
    );
  }

  Widget _buildContent() {
    switch (_state) {
      case _PermissionState.checking:
        return const Center(child: CircularProgressIndicator());

      case _PermissionState.bluetoothOff:
        return _StatusCard(
          icon: Icons.bluetooth_disabled,
          iconColor: Colors.orange,
          title: 'Bluetooth is Off',
          message:
              'Please enable Bluetooth so the app can scan for nearby devices.',
          buttonLabel: 'Check Again',
          onPressed: _checkAll,
        );

      case _PermissionState.permissionDenied:
        return _StatusCard(
          icon: Icons.lock_outline,
          iconColor: Colors.red,
          title: 'Permissions Required',
          message:
              'This app needs Bluetooth and Location access to find nearby BLE devices.',
          buttonLabel: 'Grant Permissions',
          onPressed: _checkAll,
        );

      case _PermissionState.permissionPermanentlyDenied:
        return _StatusCard(
          icon: Icons.lock,
          iconColor: Colors.red,
          title: 'Permissions Blocked',
          message:
              'Permissions were permanently denied. Please enable them in app settings.',
          buttonLabel: 'Open Settings',
          onPressed: _openSettingsAndRecheck,
        );

      case _PermissionState.ready:
        return _StatusCard(
          icon: Icons.bluetooth_searching,
          iconColor: Colors.green,
          title: 'Ready to Scan',
          message: 'All permissions granted. You\'re ready to find nearby BLE devices.',
          buttonLabel: 'Start Scanning',
          onPressed: _startScanningTest,
        );
    }
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.message,
    required this.buttonLabel,
    required this.onPressed,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String message;
  final String buttonLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 80, color: iconColor),
            const SizedBox(height: 24),
            Text(
              title,
              style: theme.textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: onPressed,
                child: Text(buttonLabel),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
