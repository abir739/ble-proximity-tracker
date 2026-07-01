import 'package:ble_tracker/domain/usecases/estimate_distance.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('EstimateDistance', () {
    const estimate = EstimateDistance(txPower: -59, pathLossExponent: 2.7);

    test('rssi equal to txPower gives roughly 1 meter', () {
      expect(estimate(-59), closeTo(1.0, 0.01));
    });

    test('weaker rssi (more negative) means a larger distance', () {
      final near = estimate(-59);
      final far = estimate(-89);

      expect(far, greaterThan(near));
    });

    test('stronger rssi (less negative) than txPower means under 1 meter', () {
      expect(estimate(-40), lessThan(1.0));
    });
  });
}
