# BLE Proximity Tracker — Project Plan

## 1. Project Overview

**Name:** BLE Proximity Tracker ("Find My Stuff")
**Domain:** Personal safety / asset tracking (IoT)
**Goal:** Demonstrate Flutter + native Android (Kotlin) integration via Platform Channels, with real BLE GATT-level communication.

**Core idea:** Scan for nearby BLE devices (earbuds, smartwatch, second phone), show real-time RSSI-based distance estimation, and alert the user when a paired device moves out of range.

---

## 2. Tech Stack

| Layer | Technology |
|---|---|
| UI / App logic | Flutter (Dart) |
| State management | Riverpod |
| Native BLE layer | Kotlin (Android BLE APIs: `BluetoothLeScanner`, GATT) |
| Bridge | Flutter Platform Channels (`MethodChannel` + `EventChannel`) |
| Local persistence | Hive or SharedPreferences (planned, Phase 4) |
| Architecture | Clean Architecture |

---

## 3. Phase Status

- [x] **Phase 1 — Setup & Permissions**: Flutter project scaffold, Android permissions (BLUETOOTH_SCAN/CONNECT, ACCESS_FINE_LOCATION), permission screen.
- [x] **Phase 2 — Native BLE Layer (Kotlin)**: `BleScannerManager` (start/stop scan, RSSI EMA smoothing alpha=0.3), `BleMethodChannel` (isBluetoothEnabled/stopScan/isScanning), `BleEventChannel` streaming scan results.
- [x] **Phase 3 — Flutter Integration**: `BleRepository`/`BleRepositoryImpl`, `BleDevice` domain entity, `ScanDevices` use case, Riverpod `ScanNotifier` (dedup by address, sort by RSSI), `ScanScreen` live device list.
- [x] **Phase 4 — Distance Estimation & Alerts**: `EstimateDistance` (log-distance path loss formula), `OutOfRangeDetector` (sustained-threshold, injectable clock), "track this device" UI, `NotificationService` (flutter_local_notifications) for out-of-range alerts. Verified via unit tests only — on-device confirmation blocked by a Windows build-lock issue, not yet manually re-tested.
- [ ] **Phase 5 — Polish & Portfolio-readiness**: settings screen (configurable threshold/scan interval), edge-case handling, domain unit tests (mostly done in Phases 3-4), README with screenshots/demo GIF, on-device confirmation of Phase 4 notifications.
- [ ] **Phase 6 — Stretch Goals (optional)**: background scanning service, multi-device tracking, proximity map view.

See the original full plan (architecture diagrams, formulas, testing/error-handling tables, CV language) for detail — phases are tracked here at a glance and updated as they complete.

---

## 4. Architecture (current)

```
lib/
 ├── core/platform_channel/     # BleChannel constants
 ├── data/
 │    ├── datasources/          # BleChannelDataSource (MethodChannel + EventChannel)
 │    └── repositories/         # BleRepositoryImpl
 │    └── services/              # NotificationService
 ├── domain/
 │    ├── entities/              # BleDevice
 │    ├── repositories/          # BleRepository (interface)
 │    └── usecases/              # ScanDevices, EstimateDistance, OutOfRangeDetector
 └── presentation/
      ├── providers/            # ble_providers.dart (Riverpod)
      └── screens/              # PermissionScreen, ScanScreen

android/app/src/main/kotlin/com/abir/ble_tracker/
 ├── ble/                        # BleScannerManager, BleDevice
 ├── channels/                   # BleMethodChannel, BleEventChannel
 └── MainActivity.kt
```

## 5. Honesty Note (for CV claims)

Only claim what's actually implemented and verified. If a metric (test coverage %, battery savings %) isn't actually measured, don't cite a number — describe the feature qualitatively instead.
