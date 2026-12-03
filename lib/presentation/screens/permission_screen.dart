import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../data/datasources/ble_channel_data_source.dart';
import '../theme/app_theme.dart';
import '../widgets/radar_pulse.dart';
import '../widgets/status_view.dart';
import 'scan_screen.dart';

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

  void _goToScanScreen() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const ScanScreen()),
    );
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
        return const StatusView(
          icon: Icons.bluetooth_searching,
          color: AppColors.accent,
          visual: SizedBox(
            width: 112,
            height: 112,
            child: Padding(
              padding: EdgeInsets.all(36),
              child: CircularProgressIndicator(strokeWidth: 3),
            ),
          ),
          title: 'Checking Bluetooth…',
          message: 'Making sure Bluetooth is on and the app has permission.',
        );

      case _PermissionState.bluetoothOff:
        return StatusView(
          icon: Icons.bluetooth_disabled,
          color: AppColors.fair,
          title: 'Bluetooth is off',
          message: 'Turn on Bluetooth so the app can find devices around you.',
          buttonLabel: 'Check again',
          onPressed: _checkAll,
        );

      case _PermissionState.permissionDenied:
        return StatusView(
          icon: Icons.lock_outline,
          color: AppColors.weak,
          title: 'Permission needed',
          message: 'To find nearby Bluetooth devices, the app needs '
              'Bluetooth access (and location on older Android versions). '
              'It never shares your location.',
          buttonLabel: 'Allow access',
          onPressed: _checkAll,
        );

      case _PermissionState.permissionPermanentlyDenied:
        return StatusView(
          icon: Icons.lock,
          color: AppColors.weak,
          title: 'Permission blocked',
          message: 'Bluetooth access was turned off for this app. '
              'Open app settings and allow "Nearby devices" to continue.',
          buttonLabel: 'Open settings',
          onPressed: _openSettingsAndRecheck,
        );

      case _PermissionState.ready:
        return StatusView(
          icon: Icons.bluetooth_searching,
          color: AppColors.accent,
          visual: const RadarPulse(color: AppColors.accent, size: 160),
          title: 'Ready to scan',
          message: 'See which Bluetooth devices are around you, how close '
              'they are, and get alerted if one gets left behind.',
          buttonLabel: 'Start scanning',
          onPressed: _goToScanScreen,
        );
    }
  }
}
