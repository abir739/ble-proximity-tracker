import 'package:ble_tracker/domain/entities/device_type.dart';
import 'package:ble_tracker/domain/usecases/classify_device.dart';
import 'package:flutter_test/flutter_test.dart';

String sig(String short) => '0000$short-0000-1000-8000-00805f9b34fb';

void main() {
  group('classifyDevice', () {
    test('nothing advertised is unknown', () {
      expect(classifyDevice(), DeviceType.unknown);
    });

    test('uses the appearance category and ignores the sub-category', () {
      expect(
        classifyDevice(appearance: 0x0040),
        DeviceType.phone,
      ); // generic phone
      expect(classifyDevice(appearance: 0x0080), DeviceType.computer);
      expect(
        classifyDevice(appearance: 0x0083),
        DeviceType.computer,
      ); // laptop sub-category
      expect(
        classifyDevice(appearance: 0x00C1),
        DeviceType.watch,
      ); // sports watch
      expect(
        classifyDevice(appearance: 0x03C1),
        DeviceType.input,
      ); // HID keyboard
      expect(classifyDevice(appearance: 0x0941), DeviceType.audio); // earbud
    });

    test('appearance 0 (generic unknown) falls through to services', () {
      expect(
        classifyDevice(appearance: 0, serviceUuids: [sig('180d')]),
        DeviceType.health,
      );
    });

    test('appearance wins over services when both are present', () {
      expect(
        classifyDevice(appearance: 0x00C0, serviceUuids: [sig('1812')]),
        DeviceType.watch,
      );
    });

    test('recognizes identifying SIG services, case-insensitively', () {
      expect(classifyDevice(serviceUuids: [sig('1812')]), DeviceType.input);
      expect(
        classifyDevice(serviceUuids: [sig('180D').toUpperCase()]),
        DeviceType.health,
      );
    });

    test('skips services that do not identify a kind', () {
      // Battery (0x180F) says nothing about the kind; Heart Rate does.
      expect(
        classifyDevice(serviceUuids: [sig('180f'), sig('180d')]),
        DeviceType.health,
      );
      expect(classifyDevice(serviceUuids: [sig('180f')]), DeviceType.unknown);
    });

    test('reads the device type from a Microsoft CDP beacon', () {
      // Real bytes captured from a Windows PC during on-device testing.
      expect(
        classifyDevice(microsoftData: [0x01, 0x09, 0x20, 0x22, 0xAE]),
        DeviceType.computer,
      );
      expect(classifyDevice(microsoftData: [0x01, 0x0F]), DeviceType.computer);
      expect(classifyDevice(microsoftData: [0x01, 0x08]), DeviceType.phone);
    });

    test('ignores other Microsoft payloads and unmapped types', () {
      expect(classifyDevice(microsoftData: [0x03, 0x09]), DeviceType.unknown);
      expect(classifyDevice(microsoftData: [0x01]), DeviceType.unknown);
      expect(
        classifyDevice(microsoftData: [0x01, 0x01]),
        DeviceType.unknown,
      ); // Xbox
    });

    test('classic device classes map to types', () {
      expect(classifyClassicDevice(0x010C), DeviceType.computer); // laptop
      expect(classifyClassicDevice(0x020C), DeviceType.phone); // smartphone
      expect(classifyClassicDevice(0x0540), DeviceType.input); // keyboard
    });

    test('audio/video is split by minor class: headphones vs TV', () {
      expect(classifyClassicDevice(0x0418), DeviceType.audio); // headphones
      expect(classifyClassicDevice(0x0404), DeviceType.audio); // headset
      expect(classifyClassicDevice(0x043C), DeviceType.tv); // TV
      expect(classifyClassicDevice(0x0424), DeviceType.tv); // set-top box
      // Uncategorized audio/video, or a camera: no honest icon for it.
      expect(classifyClassicDevice(0x0400), DeviceType.unknown);
      expect(classifyClassicDevice(0x0430), DeviceType.unknown);
    });

    test('unknown and missing classes are unknown', () {
      expect(
        classifyClassicDevice(0x1F00),
        DeviceType.unknown,
      ); // uncategorized
      expect(classifyClassicDevice(null), DeviceType.unknown);
    });

    test('ignores vendor UUIDs and malformed strings', () {
      expect(
        classifyDevice(
          serviceUuids: ['f3c9b733-1e6a-4f1a-9a2b-6b7d4d27e966', '180d', ''],
        ),
        DeviceType.unknown,
      );
    });
  });
}
