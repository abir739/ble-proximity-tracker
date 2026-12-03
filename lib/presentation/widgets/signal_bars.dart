import 'package:flutter/material.dart';

import '../formatting/signal_format.dart';
import '../theme/app_theme.dart';

Color signalColorOf(int rssi) => switch (signalStrengthOf(rssi)) {
      SignalStrength.strong => AppColors.strong,
      SignalStrength.fair => AppColors.fair,
      SignalStrength.weak => AppColors.weak,
    };

// Four rising bars, like a phone's cell-signal indicator. Lit bars use the
// signal-strength color; unlit ones stay visible but dim so the scale reads.
class SignalBars extends StatelessWidget {
  const SignalBars({super.key, required this.rssi, this.height = 18});

  final int rssi;
  final double height;

  @override
  Widget build(BuildContext context) {
    final lit = signalBarsOf(rssi);
    final color = signalColorOf(rssi);
    final barWidth = height / 4;

    return Semantics(
      label: '$lit of 4 signal bars',
      child: SizedBox(
        height: height,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var i = 1; i <= 4; i++) ...[
              if (i > 1) SizedBox(width: barWidth * 0.6),
              Container(
                width: barWidth,
                height: height * i / 4,
                decoration: BoxDecoration(
                  color: i <= lit ? color : AppColors.outline,
                  borderRadius: BorderRadius.circular(barWidth / 2),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
