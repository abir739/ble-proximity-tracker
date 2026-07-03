import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/settings_providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static const _minThreshold = 1.0;
  static const _maxThreshold = 20.0;
  static const _minSustainSeconds = 3;
  static const _maxSustainSeconds = 30;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(alertSettingsProvider);
    final notifier = ref.read(alertSettingsProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Alert Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Out-of-range distance',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Text(
            'Alert when a tracked device is estimated to be farther than '
            'this away.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          Slider(
            value: settings.thresholdMeters.clamp(_minThreshold, _maxThreshold),
            min: _minThreshold,
            max: _maxThreshold,
            divisions: (_maxThreshold - _minThreshold).toInt(),
            label: '${settings.thresholdMeters.toStringAsFixed(0)} m',
            onChanged: (value) => notifier.updateThreshold(value),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: Text('${settings.thresholdMeters.toStringAsFixed(0)} m'),
          ),
          const SizedBox(height: 24),
          Text(
            'Sustained duration',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Text(
            'How long the device must stay out of range before you get '
            'notified — avoids false alarms from a single weak reading.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          Slider(
            value: settings.sustainDuration.inSeconds
                .clamp(_minSustainSeconds, _maxSustainSeconds)
                .toDouble(),
            min: _minSustainSeconds.toDouble(),
            max: _maxSustainSeconds.toDouble(),
            divisions: _maxSustainSeconds - _minSustainSeconds,
            label: '${settings.sustainDuration.inSeconds} s',
            onChanged: (value) => notifier
                .updateSustainDuration(Duration(seconds: value.round())),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: Text('${settings.sustainDuration.inSeconds} s'),
          ),
        ],
      ),
    );
  }
}
