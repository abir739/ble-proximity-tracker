import 'package:ble_tracker/domain/usecases/found_detector.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late FoundDetector detector;

  setUp(() => detector = FoundDetector());

  test('needs three consecutive close readings', () {
    expect(detector.update(0.8), isFalse);
    expect(detector.update(0.7), isFalse);
    expect(detector.update(0.6), isTrue);
    expect(detector.isFound, isTrue);
  });

  test('a far reading in between restarts the streak', () {
    detector.update(0.8);
    detector.update(0.7);
    detector.update(2.0); // streak broken
    expect(detector.update(0.6), isFalse);
    expect(detector.update(0.6), isFalse);
    expect(detector.update(0.6), isTrue);
  });

  test('fires only once while the device stays close', () {
    for (var i = 0; i < 3; i++) {
      detector.update(0.5);
    }
    expect(detector.update(0.5), isFalse);
    expect(detector.update(0.4), isFalse);
  });

  test('hovering between found and reset distance does not re-fire', () {
    for (var i = 0; i < 3; i++) {
      detector.update(0.5);
    }
    // Drifts to 2 m (below the 3 m reset) and back: still the same "find".
    detector.update(2.0);
    for (var i = 0; i < 3; i++) {
      expect(detector.update(0.5), isFalse);
    }
    expect(detector.isFound, isTrue);
  });

  test('re-arms after the device is clearly away again', () {
    for (var i = 0; i < 3; i++) {
      detector.update(0.5);
    }
    detector.update(5.0); // beyond the reset distance
    expect(detector.isFound, isFalse);

    detector.update(0.5);
    detector.update(0.5);
    expect(detector.update(0.5), isTrue);
  });

  test('a lost device resets it, and lost readings never count as close', () {
    for (var i = 0; i < 3; i++) {
      detector.update(0.5);
    }
    detector.update(double.infinity);
    expect(detector.isFound, isFalse);

    expect(detector.update(double.infinity), isFalse);
    expect(detector.update(double.nan), isFalse);
  });
}
