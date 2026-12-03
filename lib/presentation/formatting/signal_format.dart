// Display-only helpers for turning raw RSSI / distance numbers into what the
// user actually reads. Pure Dart (no Flutter imports) so they're trivially
// unit-testable; colors are mapped separately in the widget layer.

enum SignalStrength { strong, fair, weak }

SignalStrength signalStrengthOf(int rssi) {
  if (rssi >= -60) return SignalStrength.strong;
  if (rssi >= -80) return SignalStrength.fair;
  return SignalStrength.weak;
}

// 1–4 bars. A device that shows up in the scan at all gets at least one bar,
// so "detected but weak" never looks like "no signal".
int signalBarsOf(int rssi) {
  if (rssi >= -55) return 4;
  if (rssi >= -67) return 3;
  if (rssi >= -80) return 2;
  return 1;
}

// RSSI-based distance is an estimate with roughly metre-level noise, so very
// small values are shown as "< 0.5 m" rather than a falsely precise "0.0 m",
// and anything past 10 m drops the decimal it can't honestly support.
String formatDistance(double meters) {
  if (meters.isInfinite || meters.isNaN) return 'Lost';
  if (meters < 0.5) return '< 0.5 m';
  if (meters < 10) return '${meters.toStringAsFixed(1)} m';
  return '${meters.round()} m';
}
