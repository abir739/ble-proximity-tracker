// Fires an out-of-range alert only after the distance has stayed beyond
// [thresholdMeters] continuously for [sustainDuration] — a single noisy
// reading shouldn't trigger a false alarm. Fires once per crossing; returning
// within range re-arms it for the next crossing. The clock is injectable so
// tests can simulate elapsed time without real waiting.
class OutOfRangeDetector {
  OutOfRangeDetector({
    required this.thresholdMeters,
    required this.sustainDuration,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final double thresholdMeters;
  final Duration sustainDuration;
  final DateTime Function() _now;

  DateTime? _outOfRangeSince;
  bool _alerted = false;

  // Call with each new distance reading (use double.infinity when the
  // device hasn't been seen recently). Returns true exactly on the update
  // where the sustained threshold is newly crossed.
  bool update(double distanceMeters) {
    final isOutOfRange = distanceMeters > thresholdMeters;

    if (!isOutOfRange) {
      _outOfRangeSince = null;
      _alerted = false;
      return false;
    }

    _outOfRangeSince ??= _now();
    final sustained = _now().difference(_outOfRangeSince!) >= sustainDuration;

    if (sustained && !_alerted) {
      _alerted = true;
      return true;
    }
    return false;
  }
}
