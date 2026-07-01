# Changelog

## Phase 3 — Flutter Integration
- Added `BleDevice` domain entity and `BleRepository` interface + `BleRepositoryImpl`.
- Added `ScanDevices` use case.
- Added Riverpod `ScanNotifier`/`ScanState`: dedups live scan events by MAC address, sorts by strongest RSSI first, exposes scanning/error state.
- Added `ScanScreen`: live device list with signal-strength icon, empty/scanning/error states, start/stop control.
- Wired `main.dart` with `ProviderScope`; `PermissionScreen` now navigates to `ScanScreen` once permissions are granted (replacing the Phase 2 debug-print test hook).
- Added unit tests: `BleDevice` equality, `ScanDevices` use case (mocked repository), `ScanNotifier` dedup/sort/error behavior.
- Verified end-to-end on a physical Android device (screenshots + logcat).

## Phase 2 — Native BLE Layer
- `BleScannerManager` with RSSI EMA smoothing, `BleMethodChannel`, `BleEventChannel` streaming scan results.

## Phase 1 — Setup & Permissions
- Flutter project scaffold, Android permission handling, permission screen.
