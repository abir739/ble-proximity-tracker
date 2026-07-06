abstract class GattRepository {
  // Connects to the device and returns the discovered service UUIDs.
  Future<List<String>> discoverServices(String address);

  Future<void> disconnect();
}
