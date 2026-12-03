import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

// Concentric rings expanding and fading from a center icon — a lightweight,
// dependency-free stand-in for the "radar" scanning animation common in
// BLE-finder apps, built from plain widgets (no CustomPainter needed).
class RadarPulse extends StatefulWidget {
  const RadarPulse({super.key, this.color = AppColors.accent, this.size = 160});

  final Color color;
  final double size;

  @override
  State<RadarPulse> createState() => _RadarPulseState();
}

class _RadarPulseState extends State<RadarPulse> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  static const _ringDelays = [0.0, 0.33, 0.66];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return Stack(
            alignment: Alignment.center,
            children: [
              for (final delay in _ringDelays) _buildRing(delay),
              Icon(
                Icons.bluetooth_searching,
                color: widget.color,
                size: widget.size * 0.28,
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildRing(double delay) {
    final t = (_controller.value + delay) % 1.0;
    return Opacity(
      opacity: (1 - t).clamp(0.0, 1.0),
      child: Container(
        width: widget.size * t,
        height: widget.size * t,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: widget.color, width: 2),
        ),
      ),
    );
  }
}
