import '../../../core/constants/gatt_uuids.dart';
import 'speaker_model.dart';

/// Capabilities exposed by a speaker's protocol driver.
class SpeakerCapabilities {
  const SpeakerCapabilities({
    required this.protocolName,
    required this.supportsBatteryRead,
    required this.supportsHardwareVolume,
    required this.supportsHardwareEq,
    required this.supportsPartySyncProtocol,
    required this.notes,
  });

  final String protocolName;
  final bool supportsBatteryRead;
  final bool supportsHardwareVolume;
  final bool supportsHardwareEq;
  final bool supportsPartySyncProtocol;
  final String notes;
}

/// Common speaker protocol abstraction so manufacturer-specific GATT drivers
/// (JBL PartyBoost, Sony Sound Connect, Bose, Marshall, LE Audio Auracast)
/// can be registered cleanly without changing UI or core connection services.
abstract class SpeakerProtocolDriver {
  String get protocolId;
  bool matches(List<String> serviceUuids, SpeakerTransport transport);
  SpeakerCapabilities describeCapabilities(SpeakerModel speaker);
}

/// Bluetooth SIG LE Audio Volume Control Service (0x1844) / Common Audio (0x1853).
class LeAudioStandardDriver implements SpeakerProtocolDriver {
  const LeAudioStandardDriver();

  @override
  String get protocolId => 'le_audio_sig';

  @override
  bool matches(List<String> serviceUuids, SpeakerTransport transport) {
    return serviceUuids.any(
      (u) =>
          GattUuids.matchesUuid(u, GattUuids.volumeControlService) ||
          GattUuids.matchesUuid(u, GattUuids.commonAudioService) ||
          GattUuids.matchesUuid(u, GattUuids.broadcastAudioScanService),
    );
  }

  @override
  SpeakerCapabilities describeCapabilities(SpeakerModel speaker) {
    return SpeakerCapabilities(
      protocolName: 'Bluetooth SIG LE Audio',
      supportsBatteryRead: speaker.supportsBatteryService,
      supportsHardwareVolume: speaker.supportsGattVolume,
      supportsHardwareEq: false,
      supportsPartySyncProtocol: speaker.serviceUuids.any(
        (u) => GattUuids.matchesUuid(u, GattUuids.broadcastAudioScanService),
      ),
      notes: speaker.supportsGattVolume
          ? 'Volume Control Service (0x1844) detected for direct speaker volume writes.'
          : 'LE Audio GATT services detected; inspect services for supported controls.',
    );
  }
}

/// Standard BLE GATT peripheral driver (Battery 0x180F & Device Info 0x180A).
class GenericBleSpeakerDriver implements SpeakerProtocolDriver {
  const GenericBleSpeakerDriver();

  @override
  String get protocolId => 'generic_ble';

  @override
  bool matches(List<String> serviceUuids, SpeakerTransport transport) {
    return transport == SpeakerTransport.ble ||
        transport == SpeakerTransport.dualMode;
  }

  @override
  SpeakerCapabilities describeCapabilities(SpeakerModel speaker) {
    return SpeakerCapabilities(
      protocolName: 'Standard BLE GATT Profile',
      supportsBatteryRead: speaker.supportsBatteryService,
      supportsHardwareVolume: speaker.supportsGattVolume,
      supportsHardwareEq: false,
      supportsPartySyncProtocol: false,
      notes: speaker.supportsBatteryService
          ? 'Reads live Battery Service (0x180F) and Device Info (0x180A) over GATT.'
          : 'Connected via BLE GATT. Proprietary speaker EQ/Party commands require a documented manufacturer UUID driver.',
    );
  }
}

/// Classic Bluetooth A2DP / HFP audio sink driver (queried via native OS APIs).
class ClassicA2dpDriver implements SpeakerProtocolDriver {
  const ClassicA2dpDriver();

  @override
  String get protocolId => 'classic_a2dp';

  @override
  bool matches(List<String> serviceUuids, SpeakerTransport transport) {
    return transport == SpeakerTransport.classicA2dp;
  }

  @override
  SpeakerCapabilities describeCapabilities(SpeakerModel speaker) {
    return const SpeakerCapabilities(
      protocolName: 'Classic Bluetooth Audio (A2DP / HFP)',
      supportsBatteryRead: false,
      supportsHardwareVolume: false,
      supportsHardwareEq: false,
      supportsPartySyncProtocol: false,
      notes:
          'Audio playback routes through the OS Classic Bluetooth A2DP stack. Use system volume & OS audio effects where supported.',
    );
  }
}

/// Registry resolving the most specific documented protocol driver for a speaker.
abstract final class SpeakerProtocolRegistry {
  static const List<SpeakerProtocolDriver> _drivers = [
    LeAudioStandardDriver(),
    ClassicA2dpDriver(),
    GenericBleSpeakerDriver(),
  ];

  static SpeakerProtocolDriver resolveFor(
    List<String> serviceUuids,
    SpeakerTransport transport,
  ) {
    for (final driver in _drivers) {
      if (driver.matches(serviceUuids, transport)) {
        return driver;
      }
    }
    return const GenericBleSpeakerDriver();
  }

  static SpeakerCapabilities capabilitiesOf(SpeakerModel speaker) {
    final driver = resolveFor(speaker.serviceUuids, speaker.transport);
    return driver.describeCapabilities(speaker);
  }
}
