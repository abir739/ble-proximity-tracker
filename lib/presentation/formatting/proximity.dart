// Pure helpers behind the finder view's "hot / cold" read-out. No Flutter
// imports, so they're unit-tested directly.

enum ProximityLevel { veryClose, near, nearby, far, lost }

ProximityLevel proximityOf(double meters) {
  if (meters.isInfinite || meters.isNaN) return ProximityLevel.lost;
  if (meters < 1) return ProximityLevel.veryClose;
  if (meters < 3) return ProximityLevel.near;
  if (meters < 8) return ProximityLevel.nearby;
  return ProximityLevel.far;
}

String proximityLabel(ProximityLevel level) => switch (level) {
      ProximityLevel.veryClose => 'Very close',
      ProximityLevel.near => 'Near',
      ProximityLevel.nearby => 'Nearby',
      ProximityLevel.far => 'Far',
      ProximityLevel.lost => 'Lost',
    };

// Finder "Geiger counter" pace: the closer the device, the faster the
// beep / vibration ticks. Null means stay silent (the device is lost, so a
// tick would suggest a signal that isn't there).
Duration? tickIntervalFor(ProximityLevel level) => switch (level) {
      ProximityLevel.veryClose => const Duration(milliseconds: 300),
      ProximityLevel.near => const Duration(milliseconds: 600),
      ProximityLevel.nearby => const Duration(milliseconds: 1000),
      ProximityLevel.far => const Duration(milliseconds: 1600),
      ProximityLevel.lost => null,
    };

enum DistanceTrend { closer, away, steady, unknown }

// Compares the median of the newer half of recent readings with the older
// half. The median (rather than the mean, or just the last two readings)
// means one wild RSSI sample can't flip the arrow on its own, and the dead band
// — 0.3 m or 15% of the distance, whichever is larger — ignores the normal
// jitter of a device that isn't actually moving.
DistanceTrend trendOf(List<double> recentMeters, {int minSamples = 4}) {
  final samples = recentMeters.where((m) => m.isFinite).toList();
  if (samples.length < minSamples) return DistanceTrend.unknown;

  final half = samples.length ~/ 2;
  final older = _median(samples.sublist(0, half));
  final newer = _median(samples.sublist(samples.length - half));
  final delta = newer - older;

  final deadBand = (older * 0.15) < 0.3 ? 0.3 : older * 0.15;
  if (delta.abs() < deadBand) return DistanceTrend.steady;
  return delta < 0 ? DistanceTrend.closer : DistanceTrend.away;
}

String trendLabel(DistanceTrend trend) => switch (trend) {
      DistanceTrend.closer => 'Getting closer',
      DistanceTrend.away => 'Moving away',
      DistanceTrend.steady => 'Holding steady',
      DistanceTrend.unknown => 'Reading signal…',
    };

double _median(List<double> values) {
  final sorted = [...values]..sort();
  final mid = sorted.length ~/ 2;
  return sorted.length.isOdd
      ? sorted[mid]
      : (sorted[mid - 1] + sorted[mid]) / 2;
}
