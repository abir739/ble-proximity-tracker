import 'dart:math' as math;

// Log-distance path loss model: distance = 10 ^ ((txPower - rssi) / (10 * n)).
// txPower is the calibrated RSSI at 1 meter; n is the path loss exponent
// (~2.0 in open space, 2.7-3.5 indoors where walls/obstacles attenuate more).
class EstimateDistance {
  const EstimateDistance({
    this.txPower = -59,
    this.pathLossExponent = 2.7,
  });

  final int txPower;
  final double pathLossExponent;

  double call(int rssi) {
    final exponent = (txPower - rssi) / (10 * pathLossExponent);
    return math.pow(10, exponent).toDouble();
  }
}
