# ble_tracker

Flutter app with native Android (Kotlin) BLE integration via Platform Channels — real-time RSSI-based proximity tracking and out-of-range alerts for nearby Bluetooth devices.

# About this app 

BLE Tracker is a powerful application designed to help you locate and track nearby Bluetooth Low Energy (BLE) devices. Whether you’re looking to find your lost Bluetooth-enabled gadgets or want to keep track of multiple devices, BLE Tracker is your go-to solution.

## Key Features:
Device Scanning: Easily scan and detect nearby BLE devices with a single tap.

## Progress

- **Phase 1** — Setup & permissions (done)
- **Phase 2** — Native Kotlin BLE scanning layer with EventChannel streaming (done)
- **Phase 3** — Flutter integration: Clean Architecture domain/data layers, Riverpod state, live `ScanScreen` (done)
- **Phase 4** — Distance estimation, "track this device", sustained out-of-range alerts with local notifications (done; unit-tested, on-device confirmation pending)

