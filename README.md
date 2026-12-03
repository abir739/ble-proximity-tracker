# BLE Proximity Tracker

A Flutter + native Android (Kotlin) app for finding nearby Bluetooth devices (Low Energy and Classic), tracking one of them, and getting alerted when it goes out of range — with a real GATT connection to inspect a device's services and attempt to ring it, not just passive scanning.

This project demonstrates Flutter/Kotlin Platform Channel integration and real BLE GATT communication, following Clean Architecture end to end.

<p align="center">
  <img src="docs/demo.gif" alt="Demo: scan list with device-type icons, finder, tracking a device and a Classic Bluetooth search" width="300">
  <br>
  <sub>Recorded on a Samsung Galaxy device: scan list with device-type icons → finder ("Found it!") → turning on the out-of-range alert → Classic Bluetooth search finding headphones by name.</sub>
</p>

## Features

- **Live BLE scanning** — nearby devices listed in real time, sorted by signal strength, each with a signal-strength meter and an estimated distance (log-distance path-loss model).
- **Proximity radar** — a custom-painted radar plots every device by estimated distance on a log scale. RSSI carries no direction, so a dot's angle is only a stable per-device position, and the UI says so rather than implying a bearing it can't measure.
- **Manufacturer-name fallback** — devices that don't advertise a name (common) show a friendlier "Apple Device"/"Google Device"/etc. label when the advertisement's manufacturer ID is recognized, instead of a bare "Unknown".
- **Device-type icons** — each device shows a phone / laptop / watch / headphones / TV / keyboard / health-sensor icon when it says what it is. The type is read from what the device actually broadcasts: the BLE *Appearance* value (parsed from the raw advertisement bytes, so it works below Android 13), identifying standard services such as Heart Rate, and the device-type byte in the beacon Windows PCs send (Microsoft's documented [MS-CDP] format). Devices that broadcast none of these keep a plain Bluetooth icon rather than a guess.
- **Classic Bluetooth search** — headphones, speakers, TVs and cars use Bluetooth Classic and never appear in a BLE scan. A "Search" button runs Android's ~12 s Classic discovery and lists what answers by its real name (e.g. *MDR-ZX330BT*), with an icon from its Class of Device (the minor class tells headphones from TVs). The signal shown is the single reading from the search, and the UI says so.
- **Paired-device names** — when a device paired with the phone advertises no name, the scan uses the name Android stored when pairing (or the user's rename), and marks it *Paired*.
- **Finder view** — tap a device for a full-screen "hot / cold" finder: live distance, a proximity level (very close → far → lost), pulsing rings that speed up as you get closer, and a trend ("getting closer" / "moving away") computed from the median of recent readings so one noisy sample can't flip it.
- **Vibration & sound while finding** — the finder gives short vibration ticks (and optional beeps) that get faster as you get closer, like a metal detector. Within about a metre for a few readings in a row, it shows **"Found it!"** with a longer buzz; it only re-arms after you move past 3 m, so it doesn't fire again and again at the edge. Feedback stops when the device is lost or the app goes to the background, and both can be turned on or off on the finder screen.
- **Track a device** — an "Alert me if it leaves" switch in the finder; a banner on the scan list then shows its live distance and turns red once it's out of range.
- **Lost detection** — any device that stops advertising for a few seconds is shown as *Lost* in the list, radar and finder, instead of silently keeping its last distance.
- **Out-of-range alerts** — a local notification fires once a tracked device has stayed beyond the configured distance for a sustained period (avoids false alarms from one noisy reading), including detecting the case where the device stops advertising entirely.
- **Configurable alert settings** — the out-of-range distance and sustained-duration threshold are user-adjustable and persisted.
- **Real GATT connection** — "Connect & inspect" from the finder connects to the device and discovers its actual Bluetooth services, split into SIG-defined standard services (with friendly names like Battery Service) and vendor-specific custom ones, with UUIDs shortened to a readable form.
- **Ring Device** — if a connected device exposes the standard Bluetooth SIG "Immediate Alert" service, you can trigger an alert on it. If it doesn't, the app says so plainly rather than pretending the button does something it can't.
- **Scans that keep working** — Android silently downgrades a long-running unfiltered scan after a time limit (5 minutes on the Samsung test device, found via logcat); the native layer restarts the scan before that limit so results never stop.
- **Handles the real edge cases** — Bluetooth off before scanning, Bluetooth turned off *while* scanning, permission denied/permanently denied, no devices found, GATT connection failures/timeouts — each with its own clear UI state, not a generic error screen.

## Screenshots

| | | |
|---|---|---|
| ![Nearby devices with proximity radar](docs/screenshots/scan_list.png) | ![Finder view](docs/screenshots/finder.png) | ![Tracking a device](docs/screenshots/tracking.png) |
| Scan list + proximity radar | Finder view | Tracking banner |
| ![Device details](docs/screenshots/device_details.png) | ![Alert settings](docs/screenshots/settings.png) | ![Ready to scan](docs/screenshots/ready_to_scan.png) |
| Real GATT services (standard vs custom) | Configurable alerts | Permission flow |
| ![Found it](docs/screenshots/finder_found.png) | ![Classic Bluetooth search](docs/screenshots/classic_search.png) | ![Device lost](docs/screenshots/finder_lost.png) |
| "Found it!" + device type | Classic search: real names | Lost detection |
| ![Connection refused](docs/screenshots/connect_failed.png) | | |
| Clear connection errors | | |

## Architecture

Clean Architecture on both sides of the Platform Channel boundary — the Dart side never talks to Android BLE APIs directly, and the Kotlin side never knows about Riverpod or widgets.

```mermaid
flowchart TB
    subgraph Flutter["Flutter (Dart)"]
        UI["Presentation<br/>ScanScreen · DeviceDetailScreen · SettingsScreen<br/>(Riverpod Notifiers)"]
        DOM["Domain<br/>BleDevice · ClassicDevice · EstimateDistance · OutOfRangeDetector<br/>FoundDetector · classifyDevice<br/>LookupServiceName · Repository interfaces"]
        DATA["Data<br/>BleRepositoryImpl · GattRepositoryImpl · SettingsRepositoryImpl<br/>BleChannelDataSource"]
        UI --> DOM
        DATA --> DOM
    end
    subgraph Android["Android (Kotlin)"]
        CH["MethodChannel + EventChannel"]
        SCAN["BleScannerManager<br/>(BluetoothLeScanner, RSSI smoothing,<br/>Bluetooth-state BroadcastReceiver)"]
        GATT["BleGattManager<br/>(BluetoothGatt connect/discover/write,<br/>main-thread-confined state)"]
        FB["FeedbackManager<br/>(Vibrator, ToneGenerator)"]
        CL["ClassicDiscoveryManager<br/>(Classic startDiscovery,<br/>one answer per search)"]
        CH --> SCAN
        CH --> CL
        CH --> GATT
        CH --> FB
    end
    DATA -- "MethodChannel calls /<br/>EventChannel stream" --> CH
```

```
lib/
├── core/platform_channel/     # channel name constants
├── data/
│   ├── datasources/           # BleChannelDataSource (raw MethodChannel/EventChannel calls)
│   ├── repositories/          # BleRepositoryImpl, GattRepositoryImpl, SettingsRepositoryImpl
│   └── services/              # NotificationService, FeedbackService (vibration/beeps)
├── domain/
│   ├── entities/               # BleDevice, ClassicDevice, DeviceType, AlertSettings, GattServiceInfo
│   ├── repositories/           # repository interfaces
│   └── usecases/               # EstimateDistance, OutOfRangeDetector, FoundDetector, classifyDevice, LookupServiceName, ScanDevices
└── presentation/
    ├── formatting/             # pure display logic: distance/signal format, proximity & trend, radar layout
    ├── providers/              # Riverpod state (ScanNotifier, DeviceDetailNotifier, ...)
    ├── screens/                # ScanScreen, FinderScreen, DeviceDetailScreen, SettingsScreen, PermissionScreen
    ├── theme/                  # AppTheme / AppColors (dark theme, single source of colors)
    └── widgets/                # ProximityRadar (CustomPainter), SignalBars, RadarPulse

android/app/src/main/kotlin/.../
├── ble/                        # BleScannerManager, BleGattManager, ClassicDiscoveryManager, BleDevice
├── feedback/                   # FeedbackManager (Vibrator + ToneGenerator, no audio files)
└── channels/                   # BleMethodChannel, BleEventChannel, FeedbackMethodChannel
```

## Tech Stack

| Layer | Technology |
|---|---|
| UI / state | Flutter (Dart), Riverpod |
| Native BLE | Kotlin — `BluetoothLeScanner` (scanning), `BluetoothGatt` (connect/discover/write) |
| Native Classic | Kotlin — `BluetoothAdapter.startDiscovery` + `ACTION_FOUND` broadcasts, `BluetoothClass` |
| Bridge | Flutter Platform Channels (`MethodChannel` + `EventChannel`) |
| Persistence | `shared_preferences` (alert settings) |
| Notifications | `flutter_local_notifications` |
| Haptics / sound | Kotlin — `Vibrator` / `VibratorManager`, `ToneGenerator` (on its own `MethodChannel`) |
| Permissions | `permission_handler` |
| Architecture | Clean Architecture (domain/data/presentation) |

## Setup & Running

Requires a physical Android device (API 21+) with Bluetooth LE — the emulator doesn't support real BLE hardware.

```bash
flutter pub get
flutter run
```

Grant Bluetooth and location permissions when prompted (Android needs location permission pre-Android 12, and `BLUETOOTH_SCAN`/`BLUETOOTH_CONNECT` on Android 12+, to perform BLE scans).

## Testing

```bash
flutter analyze
flutter test
```

Unit tests cover the business logic that's most worth being able to explain and prove correct, rather than thin UI/plumbing code:

- **Device types** — Appearance categories, identifying services, the Microsoft beacon byte, Classic device classes (including headphones vs TV), and the map-to-entity step for both BLE and Classic results.
- **Domain** — distance calculation, the "Found it!" detector (needs several close readings in a row, re-arms only past 3 m), sustained out-of-range detection (with an injectable clock, so tests don't need to wait in real time), service-name lookup.
- **State** — Classic search (paired first then strongest, one search at a time, friendly errors, earlier results kept on failure); `ScanNotifier` dedup/sorting, tracking, per-device last-seen times, Bluetooth-off handling; settings persistence; GATT ring-outcome mapping (success/unsupported/failed).
- **Display logic** — distance formatting, proximity levels, finder tick speed per level, the noise-resistant distance trend, and the radar's log-scale radius and stable per-device angle. These live in plain Dart functions under `presentation/formatting/` precisely so they can be tested without widgets.

Type icons and the Classic search were checked on a physical device against real devices (a Windows PC, Sony headphones, an Android TV), and the raw advertisement bytes were read from logcat to confirm devices showing no type really broadcast none. The *Paired* label is covered by unit tests only, not yet checked on a device. The native scan-restart behavior and the finder's vibration (tick speed, "Found it!" buzz, silence in the background) depend on real hardware, so they were verified on a physical device via logcat and `dumpsys vibrator_manager` rather than in unit tests.

## Known Limitations & Future Work

- **Device names**: most BLE devices don't advertise a name at all (this app does passive scanning, not a persistent GATT connection to every device) — the manufacturer-ID fallback helps but doesn't fully solve this.
- **GATT connections to phones/laptops** commonly fail (`CONNECT_FAILED`, GATT status 133/147/8/19) — most modern devices refuse unsolicited connections from strangers. This is expected Android/BLE behavior, not a bug in this app; it's exactly why the app reports connection failures clearly instead of retrying silently.
- **Rotating addresses**: many phones and laptops (e.g. Windows devices) change their Bluetooth address every few minutes for privacy, so the same physical device can appear as a new entry while its old address shows as *Lost*.
- **Screen off**: Android pauses unfiltered BLE scans while the screen is off, so scanning and alerts currently work while the app is in use.
- **Device types**: most BLE devices broadcast no type at all, so many still show a generic Bluetooth icon.
- **Classic devices** only answer the search while discoverable (usually pairing mode), take ~12 s per search, and have no live distance — just the reading from the search.
- **Finder feedback toggles** (vibrate / sound) are kept in memory only and reset when the app restarts.
- Not yet built (tracked as stretch goals, not claimed as done): background scanning as a foreground service, tracking multiple devices simultaneously, a map view of a device's last known location.
