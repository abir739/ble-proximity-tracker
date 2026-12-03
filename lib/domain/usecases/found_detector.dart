// Decides when the user has "found" the device they're looking for.
//
// Two safeguards against RSSI noise:
//  * it needs [requiredReadings] consecutive readings within [foundMeters],
//    so one lucky strong sample doesn't trigger it;
//  * hysteresis: once found, it only re-arms after the device is clearly
//    away again (beyond [resetMeters], or lost). Hovering around the found
//    threshold therefore can't fire "Found it!" over and over.
class FoundDetector {
  FoundDetector({
    this.foundMeters = 1.0,
    this.resetMeters = 3.0,
    this.requiredReadings = 3,
  }) : assert(resetMeters > foundMeters);

  final double foundMeters;
  final double resetMeters;
  final int requiredReadings;

  int _closeStreak = 0;
  bool _isFound = false;

  bool get isFound => _isFound;

  // Feed one distance reading (double.infinity when the device is lost).
  // Returns true only on the reading where the device becomes found.
  bool update(double meters) {
    if (_isFound) {
      if (!meters.isFinite || meters > resetMeters) {
        _isFound = false;
        _closeStreak = 0;
      }
      return false;
    }

    if (meters.isFinite && meters <= foundMeters) {
      _closeStreak++;
      if (_closeStreak >= requiredReadings) {
        _isFound = true;
        return true;
      }
    } else {
      _closeStreak = 0;
    }
    return false;
  }
}
