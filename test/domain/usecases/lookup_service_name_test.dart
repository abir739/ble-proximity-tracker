import 'package:ble_tracker/domain/usecases/lookup_service_name.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('LookupServiceName', () {
    const lookup = LookupServiceName();

    test('known UUID maps to its friendly name', () {
      expect(
        lookup('00001802-0000-1000-8000-00805f9b34fb'),
        'Immediate Alert',
      );
    });

    test('lookup is case-insensitive', () {
      expect(
        lookup('00001802-0000-1000-8000-00805F9B34FB'),
        'Immediate Alert',
      );
    });

    test('unknown UUID returns null rather than a guess', () {
      expect(lookup('0000ffff-0000-1000-8000-00805f9b34fb'), isNull);
    });
  });
}
