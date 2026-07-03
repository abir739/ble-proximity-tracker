# Changelog

## Phase 4 fixes — on-device verification follow-up
- Fixed a real startup bug: `main()` was blocking `runApp()` on the notification plugin's permission request, which needs an attached Activity — froze the app on the splash screen indefinitely. Notification init now runs after the first frame and is wrapped so a failure there can't block scanning/tracking.
- Simplified device tracking: tap the whole device row to track/untrack instead of a small icon-only button (more reliable tap target, easier to use).
- Local Gradle workaround for a Windows build-lock issue unrelated to app code (see `gradle.properties`/`build.gradle.kts`).

## Phase 4 — Distance Estimation & Alerts
- Added `EstimateDistance` use case: log-distance path loss formula (txPower=-59, n=2.7 default).
- Added `OutOfRangeDetector`: fires once a tracked device has been beyond the distance threshold (3m default) continuously for 10s; injectable clock for deterministic testing; re-arms after returning in range.
- Added device tracking to `ScanNotifier`/`ScanState`: `trackDevice`/`untrackDevice`, live `trackedDistanceMeters`, `isTrackedOutOfRange`; a staleness timer treats a tracked device that stops advertising as infinite distance.
- Added `NotificationService` wrapping `flutter_local_notifications`; initialized once at startup via `UncontrolledProviderScope`.
- Added Android manifest `POST_NOTIFICATIONS` permission and enabled Gradle core library desugaring (required by the notifications plugin).
- Updated `ScanScreen`: track/untrack star toggle per device, tracked-device banner (distance, in-range/out-of-range color, dismiss).
- Added unit tests: `EstimateDistance` formula behavior, `OutOfRangeDetector` sustained-threshold/re-arm/staleness logic, `ScanNotifier` tracking + alert-firing behavior.
- Not verified on-device this phase — a persistent Windows build-lock issue blocked rebuilding the APK; automated tests are the only verification so far.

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
