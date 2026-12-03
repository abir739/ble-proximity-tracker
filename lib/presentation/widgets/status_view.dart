import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

// One layout for every full-screen state in the app: permission prompts,
// "Bluetooth is off", "no devices", connection failures. Keeping a single
// widget means those states look and read the same everywhere.
class StatusView extends StatelessWidget {
  const StatusView({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    required this.message,
    this.visual,
    this.buttonLabel,
    this.onPressed,
    this.secondaryLabel,
    this.onSecondaryPressed,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String message;

  // Replaces the icon circle, e.g. with an animated RadarPulse.
  final Widget? visual;

  final String? buttonLabel;
  final VoidCallback? onPressed;
  final String? secondaryLabel;
  final VoidCallback? onSecondaryPressed;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            visual ??
                Container(
                  width: 112,
                  height: 112,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color.withValues(alpha: 0.12),
                    border: Border.all(color: color.withValues(alpha: 0.3)),
                  ),
                  child: Icon(icon, size: 52, color: color),
                ),
            const SizedBox(height: 28),
            Text(
              title,
              style: textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            Text(
              message,
              style: textTheme.bodyMedium
                  ?.copyWith(color: AppColors.textMuted, height: 1.45),
              textAlign: TextAlign.center,
            ),
            if (buttonLabel != null) ...[
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: onPressed,
                  child: Text(buttonLabel!),
                ),
              ),
            ],
            if (secondaryLabel != null) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: onSecondaryPressed,
                child: Text(secondaryLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
