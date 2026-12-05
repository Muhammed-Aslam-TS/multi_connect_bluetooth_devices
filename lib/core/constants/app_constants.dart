import 'package:flutter_blue_plus/flutter_blue_plus.dart';

/// Application-wide constants for SonicSync.
abstract final class AppConstants {
  static const String appName = 'SonicSync';
  static const String appTagline = 'Precision Multi-Speaker Audio Control';
  static const String appVersion = '1.0.0';
  static const String buildNumber = '1';

  /// FlutterBluePlus license configuration.
  /// Change to [License.commercial] and procure a FlutterBluePlus commercial
  /// license before distributing commercially.
  static const License bleLicense = License.nonprofit;

  /// Hive box names.
  static const String speakersBoxName = 'sonicsync_speakers_v1';
  static const String groupsBoxName = 'sonicsync_groups_v1';

  /// SharedPreferences keys.
  static const String prefOnboardingComplete = 'onboarding_complete';
  static const String prefNotificationsEnabled = 'notifications_enabled';
  static const String prefAutoReconnect = 'auto_reconnect_enabled';
  static const String prefCompactCards = 'compact_cards_enabled';
  static const String prefShowAllBleDevices = 'show_all_ble_devices';

  /// Native platform channel names.
  static const String classicMethodChannel = 'com.sonicsync.app/classic_audio';
  static const String classicEventChannel = 'com.sonicsync.app/classic_audio_events';

  /// BLE scan defaults.
  static const Duration defaultScanDuration = Duration(seconds: 15);
  static const Duration connectionTimeout = Duration(seconds: 18);
}
