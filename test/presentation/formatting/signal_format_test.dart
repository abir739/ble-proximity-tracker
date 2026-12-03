import 'package:ble_tracker/presentation/formatting/signal_format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('formatDistance', () {
    test('shows "< 0.5 m" instead of a falsely precise 0.0 m', () {
      expect(formatDistance(0.0), '< 0.5 m');
      expect(formatDistance(0.49), '< 0.5 m');
    });

    test('shows one decimal below 10 m', () {
      expect(formatDistance(0.5), '0.5 m');
      expect(formatDistance(3.26), '3.3 m');
      expect(formatDistance(9.94), '9.9 m');
    });

    test('rounds to whole metres from 10 m up', () {
      expect(formatDistance(10.0), '10 m');
      expect(formatDistance(15.3), '15 m');
    });

    test('shows "Lost" for infinite or NaN distance', () {
      expect(formatDistance(double.infinity), 'Lost');
      expect(formatDistance(double.nan), 'Lost');
    });
  });

  group('signalStrengthOf', () {
    test('uses -60 and -80 dBm as the boundaries', () {
      expect(signalStrengthOf(-20), SignalStrength.strong);
      expect(signalStrengthOf(-60), SignalStrength.strong);
      expect(signalStrengthOf(-61), SignalStrength.fair);
      expect(signalStrengthOf(-80), SignalStrength.fair);
      expect(signalStrengthOf(-81), SignalStrength.weak);
    });
  });

  group('signalBarsOf', () {
    test('maps RSSI to 1–4 bars', () {
      expect(signalBarsOf(-40), 4);
      expect(signalBarsOf(-55), 4);
      expect(signalBarsOf(-60), 3);
      expect(signalBarsOf(-75), 2);
      expect(signalBarsOf(-95), 1);
    });

    test('never returns 0 bars for a detected device', () {
      expect(signalBarsOf(-127), 1);
    });
  });
}
