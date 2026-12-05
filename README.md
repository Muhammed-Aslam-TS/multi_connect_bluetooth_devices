# SonicSync – Premium Bluetooth Speaker Companion App

SonicSync is a production-oriented Flutter companion application for Android and iOS designed to discover, connect, manage, and control compatible Bluetooth speakers using clean architecture, Riverpod, GoRouter, Hive CE, `flutter_blue_plus`, and native Kotlin/Swift platform integrations.

---

## Core Capabilities

- **BLE Discovery & Connection (`flutter_blue_plus`)**
  - Dynamic BLE peripheral scanning with live RSSI signal strength, advertised service UUID inspection, and compatible speaker heuristics.
  - Real GATT service discovery, Battery Service (`0x180F` / `0x2A19`) read & notifications, Device Information (`0x180A`), and LE Audio Volume Control Service (`0x1844`) support where exposed by hardware.
  - Explicit handling of Bluetooth disabled states, denied/permanently denied runtime permissions, and connection retry flows.
- **Classic Bluetooth & Native OS Audio Integration**
  - **Android (Kotlin)**: Queries bonded/active Classic Bluetooth A2DP & HFP audio devices via `BluetoothAdapter`, `BluetoothProfile.ServiceListener`, and `AudioManager.getDevices`; controls real `STREAM_MUSIC` volume & mute; dispatches media transport keys (`KeyEvent`); drives hardware `android.media.audiofx.Equalizer` and `BassBoost` when exposed by the device; checks Android 13+ LE Audio Auracast Broadcast support.
  - **iOS (Swift)**: Inspects `AVAudioSession` active Bluetooth A2DP/HFP/LE routes and live `outputVolume` via `MethodChannel` and `EventChannel`, while CoreBluetooth handles BLE GATT scanning and connection.
- **Speaker Management & Multi-Speaker Groups**
  - Persistent local speaker registry and connection history powered by `hive_ce`.
  - Rename speakers, classify speaker form factors, inspect discovered GATT services, and remove devices.
  - Create, rename, and manage speaker groups with Party Mode profiles and independent speaker controls.
- **Audio Control Interface**
  - Master volume, mute, playback transport controls, Bass/Treble shaping, and 7 EQ presets (`Normal`, `Bass Boost`, `Rock`, `Pop`, `Classical`, `Jazz`, `Custom`) wired strictly to real OS/hardware capabilities.

---

## Architecture

```text
lib/
  main.dart
  app/
    app.dart
    router.dart
    theme/
      app_colors.dart
      app_theme.dart
  core/
    constants/
      app_constants.dart
      gatt_uuids.dart
    errors/
      app_exception.dart
    utils/
      date_time_utils.dart
      rssi_utils.dart
  features/
    onboarding/
    dashboard/
    bluetooth/
      models/
      providers/
      repositories/
      screens/
      services/
        ble_connection_service.dart
        ble_scanner_service.dart
        bluetooth_permission_service.dart
        bluetooth_service.dart
        classic_bluetooth_service.dart
    speakers/
      speaker_manager.dart
      models/
      providers/
      repositories/
      screens/
    groups/
      models/
      providers/
      repositories/
      screens/
    audio/
      models/
      providers/
      screens/
      services/
      widgets/
    settings/
      providers/
      screens/
  shared/
    widgets/
```

---

## Installation & Setup

### Prerequisites
- Flutter SDK (`3.50.x` / Dart `3.14.x` or compatible stable release)
- Android Studio / Android SDK (`compileSdk = 37` required by `permission_handler_android`, `minSdk >= 23`) for Android builds
- Xcode + CocoaPods on macOS for iOS builds
- Physical Android or iOS device for Bluetooth hardware testing (simulators/emulators do not expose real Bluetooth radios)

### Install Dependencies

```bash
flutter pub get
```

### Static Analysis & Tests

```bash
flutter analyze
flutter test
```

---

## Android Build Instructions

1. Ensure `android/app/src/main/AndroidManifest.xml` permissions match your target requirements (`BLUETOOTH_SCAN`, `BLUETOOTH_CONNECT`, legacy `BLUETOOTH` / `ACCESS_FINE_LOCATION` up to API 30, `MODIFY_AUDIO_SETTINGS`).
2. Connect a physical Android device with USB debugging enabled, or build an APK/AAB:

```bash
# Debug build on connected physical device
flutter run

# Release APK
flutter build apk --release

# Release App Bundle (Play Store)
flutter build appbundle --release
```

---

## iOS Build Instructions

1. On macOS, install CocoaPods dependencies:

```bash
cd ios && pod install && cd ..
```

2. Open `ios/Runner.xcworkspace` in Xcode to select your Apple Developer Signing Team and unique Bundle Identifier.
3. Verify `ios/Runner/Info.plist` includes `NSBluetoothAlwaysUsageDescription`, `NSBluetoothPeripheralUsageDescription`, and `UIBackgroundModes` (`bluetooth-central`, `audio`).
4. Run or archive on a physical iPhone/iPad:

```bash
flutter run
flutter build ipa --release
```

---

## Known Hardware & Platform Limitations

1. **Simultaneous Multi-Speaker Audio Playback**:
   - Standard Bluetooth Classic A2DP on both Android and iOS streams audio to **one active audio sink** at a time.
   - SonicSync **does not fake** synchronized playback across arbitrary Bluetooth speakers. Synchronized multi-speaker audio requires Android LE Audio Auracast hardware support, OEM-level Dual Audio, or a dedicated manufacturer speaker-link protocol driver (extensible via `SpeakerProtocolDriver`).
2. **iOS Classic Bluetooth & Audio Controls**:
   - Apple restricts third-party apps from discovering/pairing arbitrary Classic Bluetooth devices (`ExternalAccessory` MFi program is required for proprietary Classic accessories). SonicSync uses CoreBluetooth for BLE and `AVAudioSession` to inspect active Bluetooth audio routes.
   - iOS does not allow third-party apps to programmatically override system output volume or apply a system-wide global 5-band equalizer; SonicSync displays live `AVAudioSession.outputVolume` and honestly marks system-wide EQ/volume writes as OS-restricted unless an LE Audio GATT speaker is connected.
3. **Android Global Audio Effects**:
   - `android.media.audiofx.Equalizer` and `BassBoost` attached to global audio session `0` are supported on many Android devices, though some OEM audio HALs restrict session-0 effects. SonicSync queries hardware support dynamically and disables EQ controls if the device refuses global DSP attachment.
4. **Commercial Licensing Notice (`flutter_blue_plus`)**:
   - `flutter_blue_plus` `2.3.16` uses the **FlutterBluePlus License v1.6**, which is free for personal, educational, and registered nonprofit use (`License.nonprofit`), and **requires purchasing a commercial license** (`License.commercial`) for for-profit organizations or commercial distribution. Update `AppConstants.bleLicense` in `lib/core/constants/app_constants.dart` before commercial release.
