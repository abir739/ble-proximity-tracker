# BLE Proximity Tracker

A Flutter + native Kotlin Android app that finds nearby Bluetooth devices, helps you walk to one of them, and alerts you when a tracked device leaves. BLE scanning, Classic discovery, GATT connections, vibration and sound all run in Kotlin behind Flutter Platform Channels, with Clean Architecture on both sides.

<p align="center">
  <img src="docs/demo.gif" alt="Demo: scan list with device-type icons, finder, tracking a device and a Classic Bluetooth search" width="300">
  <br>
  <sub>Recorded on a Samsung Galaxy: scan list → finder ("Found it!") → tracking alert → Classic search finding headphones by name.</sub>
</p>

## Features

- **Live scan + radar.** Devices sorted by signal, with an estimated distance (log-distance path-loss model) and a custom-painted radar. RSSI has no direction, so the radar only shows distance, and says so.
- **Device types.** Phone, laptop, watch, headphones and TV icons, read from what the device broadcasts: the BLE Appearance value, standard services, and the Windows [MS-CDP] beacon. Devices that broadcast none keep a plain Bluetooth icon.
- **Classic Bluetooth search.** Headphones, speakers and TVs don't show up in a BLE scan. A one-tap Classic search lists them by their real name (e.g. *MDR-ZX330BT*).
- **Finder.** Live distance, a "getting closer / moving away" trend based on the median of recent readings, and vibration and beep ticks that speed up as you get closer. **"Found it!"** fires after several readings within about 1 m in a row.
- **Tracking and alerts.** A notification fires when a tracked device stays beyond a distance you set for a set time. A device that goes silent counts as *Lost*.
- **Real GATT.** Connect to a device, list its standard and vendor services, and ring it if it supports Immediate Alert.
- **Edge cases handled.** Bluetooth turned off mid-scan, denied permissions, and refused connections each get a clear screen. The scan restarts every 4 minutes, because Samsung silently throttles long scans after 5 minutes (found in logcat).

## Screenshots

| | | |
|---|---|---|
| ![Scan list](docs/screenshots/scan_list.png) | ![Found it](docs/screenshots/finder_found.png) | ![Classic search](docs/screenshots/classic_search.png) |
| Scan list, radar, type icons | Finder: "Found it!" | Classic search: real names |
| ![Tracking](docs/screenshots/tracking.png) | ![GATT services](docs/screenshots/device_details.png) | ![Settings](docs/screenshots/settings.png) |
| Tracking banner | GATT services | Alert settings |

## Architecture

The Dart side never touches Android Bluetooth APIs, and the Kotlin side knows nothing about Riverpod or widgets.

```mermaid
flowchart TB
    subgraph Flutter["Flutter (Dart)"]
        UI["Presentation<br/>screens · Riverpod notifiers"]
        DOM["Domain<br/>entities · use cases · repository interfaces"]
        DATA["Data<br/>repositories · channel data source"]
        UI --> DOM
        DATA --> DOM
    end
    subgraph Android["Android (Kotlin)"]
        CH["MethodChannel + EventChannel"]
        CH --> SCAN["BleScannerManager"]
        CH --> CL["ClassicDiscoveryManager"]
        CH --> GATT["BleGattManager"]
        CH --> FB["FeedbackManager"]
    end
    DATA --> CH
```

**Stack:** Flutter, Riverpod, Kotlin (`BluetoothLeScanner`, `BluetoothGatt`, `startDiscovery`, `Vibrator`, `ToneGenerator`), `shared_preferences`, `flutter_local_notifications`, `permission_handler`.

## Run

Needs a physical Android device (API 21+); the emulator has no real Bluetooth.

```bash
flutter pub get
flutter run
```

## Tests

```bash
flutter analyze
flutter test
```

The unit tests cover the logic worth proving: distance and trend, "Found it!" and out-of-range detection (with an injectable clock), device-type classification, Classic search state, scan state, and saved settings. Hardware behavior was checked on a real phone with logcat and `dumpsys`: the scan restart, vibration timing, and the type icons against a Windows PC, Sony headphones and an Android TV. The *Paired* label is covered by unit tests only.

## Limitations

- Most BLE devices broadcast no name and no type, so many show as "Unknown" with a generic icon.
- Phones and laptops rotate their Bluetooth address for privacy, so the same device can reappear as a new entry.
- Classic devices only answer while in pairing mode, and show a single reading rather than a live distance.
- Most phones and laptops refuse GATT connections from strangers. The app reports this clearly.
- Scanning stops when the screen is off. Background scanning is not built yet.

## License

[MIT](LICENSE) © 2026 Abir Cherif
