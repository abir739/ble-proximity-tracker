import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../formatting/radar_layout.dart';
import '../theme/app_theme.dart';
import 'signal_bars.dart';

// One dot on the radar. Plain data, so the painter never touches providers.
class RadarBlip {
  const RadarBlip({
    required this.address,
    required this.distanceMeters,
    required this.rssi,
    this.isTracked = false,
  });

  final String address;
  final double distanceMeters;
  final int rssi;
  final bool isTracked;
}

// Radar view of nearby devices. A dot's distance from the centre is its
// estimated distance (log scale); its angle is NOT a direction — RSSI can't
// measure bearing — just a stable per-device position. The caption under the
// radar says so, so the UI never implies more than BLE can measure.
class ProximityRadar extends StatefulWidget {
  const ProximityRadar({
    super.key,
    required this.blips,
    required this.isScanning,
    this.maxMeters = 20,
    this.size = 240,
  });

  final List<RadarBlip> blips;
  final bool isScanning;
  final double maxMeters;
  final double size;

  // Rings drawn (and labelled) at these real-world distances.
  static const ringMeters = [1.0, 3.0, 8.0, 20.0];

  @override
  State<ProximityRadar> createState() => _ProximityRadarState();
}

class _ProximityRadarState extends State<ProximityRadar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _sweep = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  );

  @override
  void initState() {
    super.initState();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(ProximityRadar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isScanning != widget.isScanning) _syncAnimation();
  }

  // The sweep only runs while scanning: a paused scan shows a still radar,
  // and no animation ticks (or battery) are spent while nothing is updating.
  void _syncAnimation() {
    if (widget.isScanning) {
      _sweep.repeat();
    } else {
      _sweep.stop();
    }
  }

  @override
  void dispose() {
    _sweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${widget.blips.length} devices on proximity radar',
      child: RepaintBoundary(
        // RepaintBoundary isolates the 60 fps sweep from the list below, so
        // the cards aren't repainted on every animation frame.
        child: CustomPaint(
          size: Size.square(widget.size),
          painter: _RadarPainter(
            sweep: _sweep,
            blips: widget.blips,
            maxMeters: widget.maxMeters,
            showSweep: widget.isScanning,
          ),
        ),
      ),
    );
  }
}

class _RadarPainter extends CustomPainter {
  _RadarPainter({
    required this.sweep,
    required this.blips,
    required this.maxMeters,
    required this.showSweep,
  }) : super(repaint: sweep);
  // `repaint: sweep` makes the painter redraw on each animation tick
  // without rebuilding any widgets.

  static const _minBlipRadius = 18.0;

  final Animation<double> sweep;
  final List<RadarBlip> blips;
  final double maxMeters;
  final bool showSweep;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - 4;

    _paintRings(canvas, center, radius);
    if (showSweep) _paintSweep(canvas, center, radius);
    _paintBlips(canvas, center, radius);
    _paintCenter(canvas, center);
  }

  void _paintRings(Canvas canvas, Offset center, double radius) {
    canvas.drawCircle(
      center,
      radius,
      Paint()..color = AppColors.surface,
    );

    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = AppColors.outline;

    for (final meters in ProximityRadar.ringMeters) {
      // Same mapping as the blips, so a dot at 3 m sits on the 3 m ring.
      final r = _minBlipRadius +
          (radius - _minBlipRadius) *
              radarRadiusFraction(meters, maxMeters: maxMeters);
      canvas.drawCircle(center, r, ringPaint);
      _paintLabel(
        canvas,
        meters >= maxMeters ? '${meters.round()} m+' : '${meters.round()} m',
        center + Offset(0, -r + 2),
      );
    }

    // Faint cross-hairs, for the "radar" look.
    final crossPaint = Paint()
      ..color = AppColors.outline.withValues(alpha: 0.5)
      ..strokeWidth = 1;
    canvas.drawLine(
      center - Offset(radius, 0),
      center + Offset(radius, 0),
      crossPaint,
    );
    canvas.drawLine(
      center - Offset(0, radius),
      center + Offset(0, radius),
      crossPaint,
    );
  }

  void _paintLabel(Canvas canvas, String text, Offset topCenter) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          color: AppColors.textMuted,
          fontSize: 9,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, topCenter + const Offset(4, 0));
  }

  void _paintSweep(Canvas canvas, Offset center, double radius) {
    final angle = sweep.value * 2 * math.pi;
    final rect = Rect.fromCircle(center: center, radius: radius);

    // A fading wedge trailing the sweep line, rotated to the current angle.
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    canvas.translate(-center.dx, -center.dy);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        // Full-circle gradient, transparent for the first 75% and fading in
        // over the last quarter, so the trail ends exactly at the sweep line
        // (angle 0 before the canvas rotation above).
        ..shader = SweepGradient(
          colors: [
            AppColors.accent.withValues(alpha: 0),
            AppColors.accent.withValues(alpha: 0),
            AppColors.accent.withValues(alpha: 0.28),
          ],
          stops: const [0, 0.75, 1],
        ).createShader(rect),
    );
    canvas.restore();

    canvas.drawLine(
      center,
      center + Offset(math.cos(angle), math.sin(angle)) * radius,
      Paint()
        ..color = AppColors.accent.withValues(alpha: 0.7)
        ..strokeWidth = 1.5,
    );
  }

  void _paintBlips(Canvas canvas, Offset center, double radius) {
    // Tracked device last, so it's drawn on top of any overlapping dot.
    final ordered = [...blips]
      ..sort((a, b) => (a.isTracked ? 1 : 0).compareTo(b.isTracked ? 1 : 0));

    for (final blip in ordered) {
      if (blip.distanceMeters.isInfinite) continue;

      // Offset from the centre by _minBlipRadius so a device right next to
      // the phone isn't hidden under the "you" dot.
      final r = _minBlipRadius +
          (radius - _minBlipRadius) *
              radarRadiusFraction(blip.distanceMeters, maxMeters: maxMeters);
      final angle = radarAngleFor(blip.address);
      final position = center + Offset(math.cos(angle), math.sin(angle)) * r;
      final color = signalColorOf(blip.rssi);
      final dotRadius = blip.isTracked ? 7.0 : 5.0;

      // Soft glow behind the dot.
      canvas.drawCircle(
        position,
        dotRadius * 2.4,
        Paint()
          ..color = color.withValues(alpha: 0.18)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
      canvas.drawCircle(position, dotRadius, Paint()..color = color);

      if (blip.isTracked) {
        canvas.drawCircle(
          position,
          dotRadius + 5,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = AppColors.accent,
        );
      }
    }
  }

  void _paintCenter(Canvas canvas, Offset center) {
    // "You" — the phone doing the scanning.
    canvas.drawCircle(center, 9, Paint()..color = AppColors.accent.withValues(alpha: 0.25));
    canvas.drawCircle(center, 5, Paint()..color = AppColors.accent);
  }

  @override
  bool shouldRepaint(_RadarPainter oldDelegate) =>
      oldDelegate.blips != blips ||
      oldDelegate.maxMeters != maxMeters ||
      oldDelegate.showSweep != showSweep;
}
