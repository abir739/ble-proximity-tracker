// What kind of device an advertisement says it is. Kept deliberately coarse:
// it only drives an icon, and "unknown" is the honest answer for most devices.
enum DeviceType {
  phone,
  computer,
  watch,
  audio,
  tv,
  input,
  tag,
  health,
  unknown,
}
