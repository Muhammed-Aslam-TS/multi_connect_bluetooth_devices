/// Standard Bluetooth SIG GATT Service and Characteristic UUIDs,
/// plus documented speaker-compatible audio & companion service UUIDs.
abstract final class GattUuids {
  // Standard Bluetooth SIG Services
  static const String genericAccessService = '1800';
  static const String genericAttributeService = '1801';
  static const String deviceInformationService = '180a';
  static const String batteryService = '180f';
  static const String audioInputControlService = '1843';
  static const String volumeControlService = '1844';
  static const String audioStreamControlService = '184e';
  static const String publishedAudioCapabilitiesService = '1850';
  static const String broadcastAudioScanService = '184f';
  static const String commonAudioService = '1853';

  // Standard Characteristics
  static const String deviceNameChar = '2a00';
  static const String appearanceChar = '2a01';
  static const String batteryLevelChar = '2a19';
  static const String manufacturerNameChar = '2a29';
  static const String modelNumberChar = '2a24';
  static const String firmwareRevisionChar = '2a26';
  static const String hardwareRevisionChar = '2a27';

  // LE Audio Volume Control Service Characteristics (Bluetooth SIG)
  static const String volumeStateChar = '2b7d';
  static const String volumeControlPointChar = '2b7e';
  static const String volumeFlagsChar = '2b7f';

  // Known audio-related UUID prefixes/keywords used to identify likely
  // speaker/audio peripherals during BLE scanning without faking compatibility.
  static const List<String> audioServiceUuids = [
    batteryService,
    deviceInformationService,
    volumeControlService,
    audioStreamControlService,
    publishedAudioCapabilitiesService,
    broadcastAudioScanService,
    commonAudioService,
    // Google Fast Pair / Audio companion advertisement
    'fe2c',
    // Bose / Sony / Harman / Marshall / Sonos common BLE companion UUIDs
    'febe',
    'fe07',
    'fddf',
    'fe26',
  ];

  /// Normalized short or full UUID comparison helper.
  static bool matchesUuid(String actualUuid, String targetShortOrFull) {
    final normalizedActual = actualUuid.toLowerCase().trim();
    final normalizedTarget = targetShortOrFull.toLowerCase().trim();
    if (normalizedActual == normalizedTarget) return true;
    if (normalizedTarget.length == 4) {
      return normalizedActual == '0000$normalizedTarget-0000-1000-8000-00805f9b34fb' ||
          normalizedActual == normalizedTarget;
    }
    return false;
  }
}
