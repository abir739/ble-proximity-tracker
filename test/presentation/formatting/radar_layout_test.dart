import 'dart:math' as math;

import 'package:ble_tracker/presentation/formatting/radar_layout.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('radarRadiusFraction', () {
    test('is 0 at the centre for zero or invalid distance', () {
      expect(radarRadiusFraction(0), 0);
      expect(radarRadiusFraction(-1), 0);
      expect(radarRadiusFraction(double.nan), 0);
    });

    test('reaches the edge at maxMeters and clamps beyond it', () {
      expect(radarRadiusFraction(20, maxMeters: 20), closeTo(1, 1e-9));
      expect(radarRadiusFraction(50, maxMeters: 20), 1);
      expect(radarRadiusFraction(double.infinity), 1);
    });

    test('grows monotonically with distance', () {
      final near = radarRadiusFraction(1);
      final mid = radarRadiusFraction(5);
      final far = radarRadiusFraction(15);
      expect(near, lessThan(mid));
      expect(mid, lessThan(far));
    });

    test('log scale gives the near range more room than linear', () {
      // 2 m of a 20 m range is 10% linearly; on the log scale it should
      // take up a much larger share of the radius.
      expect(radarRadiusFraction(2, maxMeters: 20), greaterThan(0.3));
    });
  });

  group('radarAngleFor', () {
    test('is stable for the same address', () {
      expect(
        radarAngleFor('C0:CD:D6:8F:D9:D6'),
        radarAngleFor('C0:CD:D6:8F:D9:D6'),
      );
    });

    test('differs for different addresses', () {
      expect(
        radarAngleFor('C0:CD:D6:8F:D9:D6'),
        isNot(radarAngleFor('E4:38:19:28:D3:D7')),
      );
    });

    test('stays within one full turn', () {
      for (final address in ['', 'A', '28:EE:35:9E:5C:77', 'FF:FF:FF:FF:FF:FF']) {
        final angle = radarAngleFor(address);
        expect(angle, greaterThanOrEqualTo(0));
        expect(angle, lessThanOrEqualTo(2 * math.pi));
      }
    });
  });
}
