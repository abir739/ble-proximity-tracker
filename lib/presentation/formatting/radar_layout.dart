import 'dart:math' as math;

// Pure layout math for the proximity radar, kept free of Flutter so it can
// be unit-tested directly.
//
// Honesty note: RSSI gives an (approximate) distance but no direction. Only
// the RADIUS of a dot carries information; its ANGLE is a stable hash of the
// device address, purely so dots don't overlap or jump around between scans.

// Log scale: most real devices sit within a few metres, so a linear scale
// would crowd them all into the centre. log(1 + d) spreads the near range
// out while still fitting far devices on screen.
double radarRadiusFraction(double meters, {double maxMeters = 20}) {
  if (meters.isNaN || meters <= 0) return 0;
  if (meters.isInfinite) return 1;
  final fraction = math.log(1 + meters) / math.log(1 + maxMeters);
  return fraction.clamp(0.0, 1.0);
}

// FNV-1a over the address's code units. Dart's String.hashCode isn't
// guaranteed stable across app runs, so a device could otherwise jump to a
// new angle every launch.
double radarAngleFor(String address) {
  var hash = 0x811c9dc5;
  for (final unit in address.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0xFFFFFFFF;
  }
  return (hash / 0xFFFFFFFF) * 2 * math.pi;
}
