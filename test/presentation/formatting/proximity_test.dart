import 'package:ble_tracker/presentation/formatting/proximity.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('proximityOf', () {
    test('maps distance to levels at 1 / 3 / 8 m boundaries', () {
      expect(proximityOf(0.2), ProximityLevel.veryClose);
      expect(proximityOf(0.99), ProximityLevel.veryClose);
      expect(proximityOf(1), ProximityLevel.near);
      expect(proximityOf(2.9), ProximityLevel.near);
      expect(proximityOf(3), ProximityLevel.nearby);
      expect(proximityOf(7.9), ProximityLevel.nearby);
      expect(proximityOf(8), ProximityLevel.far);
      expect(proximityOf(30), ProximityLevel.far);
    });

    test('infinite or NaN distance is lost', () {
      expect(proximityOf(double.infinity), ProximityLevel.lost);
      expect(proximityOf(double.nan), ProximityLevel.lost);
    });
  });

  group('tickIntervalFor', () {
    test('ticks faster the closer the device is', () {
      final intervals = [
        ProximityLevel.far,
        ProximityLevel.nearby,
        ProximityLevel.near,
        ProximityLevel.veryClose,
      ].map((l) => tickIntervalFor(l)!.inMilliseconds).toList();
      for (var i = 1; i < intervals.length; i++) {
        expect(intervals[i], lessThan(intervals[i - 1]));
      }
    });

    test('stays silent when the device is lost', () {
      expect(tickIntervalFor(ProximityLevel.lost), isNull);
    });
  });

  group('trendOf', () {
    test('is unknown until there are enough readings', () {
      expect(trendOf([]), DistanceTrend.unknown);
      expect(trendOf([3, 2, 1]), DistanceTrend.unknown);
    });

    test('detects getting closer', () {
      expect(trendOf([5, 4.8, 4.5, 3, 2.6, 2.2]), DistanceTrend.closer);
    });

    test('detects moving away', () {
      expect(trendOf([1, 1.2, 1.1, 2.5, 3, 3.4]), DistanceTrend.away);
    });

    test('treats normal jitter around the same distance as steady', () {
      expect(trendOf([2.0, 2.2, 1.9, 2.1, 2.0, 2.2]), DistanceTrend.steady);
    });

    test('a single noisy spike does not flip the trend', () {
      // Steady around 2 m with one wild 6 m reading at the end.
      expect(trendOf([2, 2, 2, 2, 2, 2, 2, 6]), DistanceTrend.steady);
    });

    test('ignores infinite (lost) readings in the window', () {
      expect(
        trendOf([5, double.infinity, 4.6, 4.4, 2.5, 2.2, 2.0]),
        DistanceTrend.closer,
      );
    });
  });
}
