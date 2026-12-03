import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/settings_providers.dart';
import '../theme/app_theme.dart';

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
    final meters = settings.thresholdMeters.round();
    final seconds = settings.sustainDuration.inSeconds;

    return Scaffold(
      appBar: AppBar(title: const Text('Alert settings')),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            _SummaryCard(meters: meters, seconds: seconds),
            const SizedBox(height: 16),
            _SliderCard(
              icon: Icons.social_distance,
              title: 'Out-of-range distance',
              description:
                  'Alert when the tracked device is estimated to be farther '
                  'away than this.',
              valueLabel: '$meters m',
              value: settings.thresholdMeters
                  .clamp(_minThreshold, _maxThreshold),
              min: _minThreshold,
              max: _maxThreshold,
              divisions: (_maxThreshold - _minThreshold).toInt(),
              minLabel: '${_minThreshold.toInt()} m',
              maxLabel: '${_maxThreshold.toInt()} m',
              onChanged: notifier.updateThreshold,
            ),
            const SizedBox(height: 12),
            _SliderCard(
              icon: Icons.timer_outlined,
              title: 'Wait before alerting',
              description:
                  'How long it must stay out of range first, so a single '
                  'weak reading never triggers a false alarm.',
              valueLabel: '$seconds s',
              value: seconds
                  .clamp(_minSustainSeconds, _maxSustainSeconds)
                  .toDouble(),
              min: _minSustainSeconds.toDouble(),
              max: _maxSustainSeconds.toDouble(),
              divisions: _maxSustainSeconds - _minSustainSeconds,
              minLabel: '$_minSustainSeconds s',
              maxLabel: '$_maxSustainSeconds s',
              onChanged: (value) => notifier
                  .updateSustainDuration(Duration(seconds: value.round())),
            ),
            const SizedBox(height: 20),
            const _AccuracyNote(),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.meters, required this.seconds});

  final int meters;
  final int seconds;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [AppColors.accent.withValues(alpha: 0.16), AppColors.surface],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.notifications_active, color: AppColors.accent),
          const SizedBox(width: 14),
          Expanded(
            child: Text.rich(
              TextSpan(
                text: "You'll be notified if a tracked device stays beyond ",
                children: [
                  _bold('$meters m'),
                  const TextSpan(text: ' for '),
                  _bold('$seconds s'),
                  const TextSpan(text: '.'),
                ],
              ),
              style: textTheme.bodyLarge?.copyWith(height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  TextSpan _bold(String text) => TextSpan(
        text: text,
        style: const TextStyle(
          fontWeight: FontWeight.w800,
          color: AppColors.accent,
        ),
      );
}

class _SliderCard extends StatelessWidget {
  const _SliderCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.valueLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.minLabel,
    required this.maxLabel,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String description;
  final String valueLabel;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final String minLabel;
  final String maxLabel;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final muted = textTheme.bodySmall?.copyWith(color: AppColors.textMuted);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.textMuted, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  valueLabel,
                  style: const TextStyle(
                    color: AppColors.accent,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(description, style: muted?.copyWith(height: 1.4)),
          Slider(
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            label: valueLabel,
            onChanged: onChanged,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [Text(minLabel, style: muted), Text(maxLabel, style: muted)],
            ),
          ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}

class _AccuracyNote extends StatelessWidget {
  const _AccuracyNote();

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.info_outline, color: AppColors.textMuted, size: 18),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            'Distances are estimated from Bluetooth signal strength. Walls, '
            'bodies and pockets weaken the signal, so treat them as rough '
            'estimates, not exact measurements.',
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: AppColors.textMuted, height: 1.4),
          ),
        ),
      ],
    );
  }
}
