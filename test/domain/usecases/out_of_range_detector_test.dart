import 'package:ble_tracker/domain/usecases/out_of_range_detector.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('OutOfRangeDetector', () {
    late DateTime fakeNow;
    late OutOfRangeDetector detector;

    setUp(() {
      fakeNow = DateTime(2026, 1, 1, 12, 0, 0);
      detector = OutOfRangeDetector(
        thresholdMeters: 3.0,
        sustainDuration: const Duration(seconds: 10),
        now: () => fakeNow,
      );
    });

    test('does not fire while within threshold', () {
      expect(detector.update(1.5), isFalse);
    });

    test('does not fire immediately on crossing the threshold', () {
      expect(detector.update(5.0), isFalse);
    });

    test('does not fire before the sustain duration elapses', () {
      detector.update(5.0);
      fakeNow = fakeNow.add(const Duration(seconds: 9));

      expect(detector.update(5.0), isFalse);
    });

    test('fires once the threshold has been crossed for the full sustain duration', () {
      detector.update(5.0);
      fakeNow = fakeNow.add(const Duration(seconds: 10));

      expect(detector.update(5.0), isTrue);
    });

    test('does not fire again on subsequent updates while still out of range', () {
      detector.update(5.0);
      fakeNow = fakeNow.add(const Duration(seconds: 10));
      detector.update(5.0);

      fakeNow = fakeNow.add(const Duration(seconds: 5));
      expect(detector.update(5.0), isFalse);
    });

    test('returning within range resets the timer, and re-crossing fires again', () {
      detector.update(5.0);
      fakeNow = fakeNow.add(const Duration(seconds: 10));
      detector.update(5.0); // first alert

      expect(detector.update(1.0), isFalse); // back in range — resets

      fakeNow = fakeNow.add(const Duration(seconds: 5));
      expect(detector.update(5.0), isFalse); // out again, not sustained yet

      fakeNow = fakeNow.add(const Duration(seconds: 10));
      expect(detector.update(5.0), isTrue); // sustained again — fires
    });

    test('an infinite distance (device not seen) counts as out of range', () {
      detector.update(double.infinity);
      fakeNow = fakeNow.add(const Duration(seconds: 10));

      expect(detector.update(double.infinity), isTrue);
    });
  });
}
