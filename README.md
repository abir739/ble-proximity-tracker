# ble_tracker

Flutter app with native Android (Kotlin) BLE integration via Platform Channels — real-time RSSI-based proximity tracking and out-of-range alerts for nearby Bluetooth devices.

## Progress

- **Phase 1** — Setup & permissions (done)
- **Phase 2** — Native Kotlin BLE scanning layer with EventChannel streaming (done)
- **Phase 3** — Flutter integration: Clean Architecture domain/data layers, Riverpod state, live `ScanScreen` (done)
- **Phase 4** — Distance estimation, "track this device", sustained out-of-range alerts with local notifications (done; unit-tested, on-device confirmation pending)

See [PROJECT_PLAN.md](PROJECT_PLAN.md) for the full phase breakdown and [CHANGELOG.md](CHANGELOG.md) for what changed in each phase.

