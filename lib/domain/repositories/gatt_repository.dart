enum RingResult { success, unsupported, failed }

abstract class GattRepository {
  // Connects to the device and returns the discovered service UUIDs.
  Future<List<String>> discoverServices(String address);

  // Attempts to trigger an alert on the currently connected device via the
  // standard Immediate Alert service. Returns `unsupported` (not an error)
  // when the device doesn't expose that service.
  Future<RingResult> ringDevice();

  Future<void> disconnect();
}
