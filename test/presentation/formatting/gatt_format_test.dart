import 'package:ble_tracker/presentation/formatting/gatt_format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('shortUuid / isStandardUuid', () {
    test('shortens a Bluetooth SIG UUID to its 16-bit form', () {
      const battery = '0000180f-0000-1000-8000-00805f9b34fb';
      expect(isStandardUuid(battery), isTrue);
      expect(shortUuid(battery), '0x180F');
    });

    test('is case-insensitive', () {
      expect(shortUuid('00001800-0000-1000-8000-00805F9B34FB'), '0x1800');
    });

    test('keeps the first and last groups of a vendor UUID', () {
      const vendor = 'f3c9b733-e512-4590-ba98-6b7d4d27e966';
      expect(isStandardUuid(vendor), isFalse);
      expect(shortUuid(vendor), 'f3c9b733…6b7d4d27e966');
    });

    test('a vendor value on the SIG base is custom but still shortened', () {
      // 0xFF10 uses the SIG base UUID but isn't a SIG-defined service.
      const vendorOnSigBase = '0000ff10-0000-1000-8000-00805f9b34fb';
      expect(isStandardUuid(vendorOnSigBase), isFalse);
      expect(shortUuid(vendorOnSigBase), '0xFF10');
    });

    test('treats a SIG-style UUID with a non-SIG suffix as custom', () {
      // Same 0000xxxx prefix but a different base: not a SIG-assigned UUID.
      const lookalike = '0000ff10-0000-1000-8000-0000000000ff';
      expect(isStandardUuid(lookalike), isFalse);
    });

    test('passes anything unexpected through unchanged', () {
      expect(shortUuid('not-a-uuid'), 'not-a-uuid');
    });
  });

  group('friendlyConnectionError', () {
    test('explains a refused connection', () {
      final text = friendlyConnectionError(
        'PlatformException(CONNECT_FAILED, GATT status 133, null, null)',
      );
      expect(text, contains("didn't accept the connection"));
    });

    test('distinguishes a connect timeout', () {
      final text = friendlyConnectionError(
        'PlatformException(CONNECT_FAILED, Timed out waiting to connect, null, null)',
      );
      expect(text, contains("didn't respond in time"));
    });

    test('maps discovery, permission and Bluetooth-off codes', () {
      expect(
        friendlyConnectionError('PlatformException(DISCOVERY_FAILED, status=129, null, null)'),
        contains('did not share its services'),
      );
      expect(
        friendlyConnectionError('PlatformException(PERMISSION_DENIED, BLUETOOTH_CONNECT not granted, null, null)'),
        contains('permission'),
      );
      expect(
        friendlyConnectionError('PlatformException(BT_DISABLED, Bluetooth is off or unavailable, null, null)'),
        contains('Bluetooth is off'),
      );
    });

    test('falls back to the platform message for unknown codes', () {
      expect(
        friendlyConnectionError('PlatformException(NOT_CONNECTED, No active GATT connection, null, null)'),
        'No active GATT connection',
      );
    });

    test('handles null, empty and non-platform errors', () {
      expect(friendlyConnectionError(null), contains('unknown reason'));
      expect(friendlyConnectionError('  '), contains('unknown reason'));
      expect(friendlyConnectionError('Something odd'), 'Something odd');
    });
  });
}
