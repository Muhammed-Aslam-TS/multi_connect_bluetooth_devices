import 'package:flutter_test/flutter_test.dart';
import 'package:multi_connect_bluetooth_speakers/core/utils/rssi_utils.dart';
import 'package:multi_connect_bluetooth_speakers/features/audio/models/audio_control_state.dart';
import 'package:multi_connect_bluetooth_speakers/features/bluetooth/models/discovered_device.dart';
import 'package:multi_connect_bluetooth_speakers/features/groups/models/speaker_group_model.dart';
import 'package:multi_connect_bluetooth_speakers/features/speakers/models/speaker_model.dart';
import 'package:multi_connect_bluetooth_speakers/features/speakers/models/speaker_protocol.dart';
import 'package:multi_connect_bluetooth_speakers/features/speakers/speaker_manager.dart';

void main() {
  group('DiscoveredDevice compatibility heuristics', () {
    test('identifies audio candidate from standard GATT UUIDs', () {
      final device = DiscoveredDevice(
        id: 'AA:BB:CC:DD:EE:01',
        name: 'Custom Peripheral',
        rssi: -62,
        serviceUuids: const ['00001844-0000-1000-8000-00805f9b34fb'],
        connectable: true,
        lastSeen: DateTime(2026, 1, 1),
      );
      expect(device.hasKnownAudioService, isTrue);
      expect(device.isCompatibleCandidate, isTrue);
    });

    test('identifies audio candidate from speaker name keywords', () {
      final device = DiscoveredDevice(
        id: 'AA:BB:CC:DD:EE:02',
        name: 'Studio Soundbar Pro',
        rssi: -70,
        serviceUuids: const [],
        connectable: true,
        lastSeen: DateTime(2026, 1, 1),
      );
      expect(device.isCompatibleCandidate, isTrue);
    });

    test('does not misclassify unrelated unnamed BLE beacon', () {
      final device = DiscoveredDevice(
        id: 'AA:BB:CC:DD:EE:03',
        name: '',
        rssi: -88,
        serviceUuids: const ['0000feed-0000-1000-8000-00805f9b34fb'],
        connectable: false,
        lastSeen: DateTime(2026, 1, 1),
      );
      expect(device.displayName, 'Unnamed BLE Device');
      expect(device.isCompatibleCandidate, isFalse);
    });
  });

  group('SpeakerModel persistence & protocol resolution', () {
    test('never restores stale connected state from persistence', () {
      final original = SpeakerModel(
        id: '11:22:33:44:55:66',
        name: 'Desk Monitor',
        customName: 'Studio Left',
        transport: SpeakerTransport.ble,
        speakerType: SpeakerType.studio,
        connectionStatus: SpeakerConnectionStatus.connected,
        batteryLevel: 84,
        supportsBatteryService: true,
        supportsGattVolume: true,
        serviceUuids: const ['180f', '1844'],
        lastConnectedAt: DateTime(2026, 6, 15, 10, 30),
      );

      final restored = SpeakerModel.fromMap(original.toPersistenceMap());
      expect(restored.displayName, 'Studio Left');
      expect(restored.connectionStatus, SpeakerConnectionStatus.disconnected);
      expect(restored.batteryLevel, 84);
      expect(restored.supportsGattVolume, isTrue);
    });

    test('resolves LE Audio SIG protocol driver when 0x1844 is present', () {
      final driver = SpeakerProtocolRegistry.resolveFor(
        const ['00001844-0000-1000-8000-00805f9b34fb'],
        SpeakerTransport.ble,
      );
      expect(driver.protocolId, 'le_audio_sig');
    });
  });

  group('AudioControlState & RssiUtils', () {
    test('parses native audio capability map accurately', () {
      final state = AudioControlState.fromNativeMap({
        'platform': 'android',
        'volume': 0.72,
        'volumeWritable': true,
        'isMuted': false,
        'equalizerSupported': true,
        'equalizerEnabled': true,
        'minBandLevel': -1500,
        'maxBandLevel': 1500,
        'bands': [
          {'index': 0, 'centerFreqHz': 60, 'levelMillibels': 300},
          {'index': 1, 'centerFreqHz': 230, 'levelMillibels': 0},
        ],
        'bassBoostSupported': true,
        'bassBoostStrength': 400,
        'mediaControlsSupported': true,
        'multiStreamAudioSupported': false,
        'multiStreamTechnology': 'Standard A2DP (Single active audio sink)',
        'activeOutputs': [
          {
            'name': 'Living Room Speaker',
            'transport': 'bluetooth_a2dp',
            'address': 'AA:BB:CC:DD:EE:FF',
          },
        ],
      });

      expect(state.volume, closeTo(0.72, 0.001));
      expect(state.equalizerSupported, isTrue);
      expect(state.bands.length, 2);
      expect(state.bands.first.frequencyLabel, '60Hz');
      expect(state.activeOutputs.single.isBluetooth, isTrue);
      expect(state.multiStreamAudioSupported, isFalse);
    });

    test('computes RSSI bars and quality labels', () {
      expect(RssiUtils.signalBars(-50), 4);
      expect(RssiUtils.signalBars(-75), 2);
      expect(RssiUtils.qualityLabel(-60), 'Good');
    });

    test('SpeakerGroupModel round-trips through persistence map', () {
      final group = SpeakerGroupModel(
        id: 'grp_1',
        name: 'Patio',
        speakerIds: const ['id_1', 'id_2'],
        isPartyMode: true,
        createdAt: DateTime(2026, 5, 1),
      );
      final restored = SpeakerGroupModel.fromMap(group.toPersistenceMap());
      expect(restored.name, 'Patio');
      expect(restored.speakerIds, const ['id_1', 'id_2']);
      expect(restored.isPartyMode, isTrue);
    });

    test('SpeakerManager.resolveBestSpeakerName prefers GATT/real names', () {
      expect(
        SpeakerManager.resolveBestSpeakerName(
          currentName: 'Unnamed BLE Device',
          gattDeviceName: 'JBL Flip 6',
          manufacturerName: 'Harman',
          modelNumber: 'Flip 6',
        ),
        'JBL Flip 6',
      );
      expect(
        SpeakerManager.resolveBestSpeakerName(
          currentName: 'Unnamed BLE Device',
          gattDeviceName: null,
          manufacturerName: 'Sony',
          modelNumber: 'SRS-XB43',
        ),
        'Sony SRS-XB43',
      );
      expect(
        SpeakerManager.resolveBestSpeakerName(
          currentName: 'My Soundbar',
          gattDeviceName: '',
        ),
        'My Soundbar',
      );
    });
  });
}
