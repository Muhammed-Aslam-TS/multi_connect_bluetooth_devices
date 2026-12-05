import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import '../bluetooth/models/classic_audio_device.dart';
import '../bluetooth/models/discovered_device.dart';
import '../bluetooth/services/ble_connection_service.dart';
import '../bluetooth/services/classic_bluetooth_service.dart';
import 'models/speaker_model.dart';
import 'models/speaker_protocol.dart';
import 'repositories/speaker_repository.dart';

/// Coordinates speaker persistence, live BLE GATT connection lifecycle,
/// battery/device-info hydration, and Classic Bluetooth audio status syncing.
class SpeakerManager {
  SpeakerManager({
    required this.repository,
    required this.bleConnectionService,
    required this.classicBluetoothService,
  });

  final SpeakerRepository repository;
  final BleConnectionService bleConnectionService;
  final ClassicBluetoothService classicBluetoothService;

  List<SpeakerModel> loadSavedSpeakers() => repository.getAllSpeakers();

  Future<SpeakerModel> saveDiscoveredBleSpeaker(DiscoveredDevice device) async {
    final existing = repository.getById(device.id);
    final driver = SpeakerProtocolRegistry.resolveFor(
      device.serviceUuids,
      SpeakerTransport.ble,
    );
    final incomingName = device.name.trim();
    final resolvedName = incomingName.isNotEmpty
        ? incomingName
        : (existing != null && !isPlaceholderName(existing.name)
            ? existing.name
            : device.displayName);

    final speaker = (existing ??
            SpeakerModel(
              id: device.id,
              name: resolvedName,
              transport: SpeakerTransport.ble,
              speakerType: _inferSpeakerType(resolvedName),
            ))
        .copyWith(
      name: resolvedName,
      rssi: device.rssi,
      serviceUuids: device.serviceUuids.isNotEmpty
          ? device.serviceUuids
          : existing?.serviceUuids,
      protocolId: driver.protocolId,
    );
    await repository.saveSpeaker(speaker);
    return speaker;
  }

  Future<SpeakerModel> saveClassicDevice(ClassicAudioDevice device) async {
    final existing = repository.getById(device.id);
    final type = _typeFromCategory(device.deviceCategory, device.name);
    final speaker = (existing ??
            SpeakerModel(
              id: device.id,
              name: device.name,
              transport: SpeakerTransport.classicA2dp,
              speakerType: type,
            ))
        .copyWith(
      name: device.name,
      transport: existing?.transport == SpeakerTransport.ble
          ? SpeakerTransport.dualMode
          : SpeakerTransport.classicA2dp,
      connectionStatus: device.isConnected
          ? SpeakerConnectionStatus.connected
          : SpeakerConnectionStatus.disconnected,
      isActiveAudioRoute: device.isActiveAudioRoute,
      protocolId: 'classic_a2dp',
      lastConnectedAt: device.isConnected
          ? DateTime.now()
          : existing?.lastConnectedAt,
    );
    await repository.saveSpeaker(speaker);
    return speaker;
  }

  Future<SpeakerModel> connectBleSpeaker(
    SpeakerModel speaker, {
    required void Function(SpeakerModel updated) onUpdate,
  }) async {
    final connecting = speaker.copyWith(
      connectionStatus: SpeakerConnectionStatus.connecting,
      clearError: true,
    );
    onUpdate(connecting);

    final services = await bleConnectionService.connectAndDiscover(
      speaker.id,
      onConnectionChanged: (state) {
        if (state == BluetoothConnectionState.disconnected) {
          final current = repository.getById(speaker.id) ?? connecting;
          onUpdate(
            current.copyWith(
              connectionStatus: SpeakerConnectionStatus.disconnected,
            ),
          );
        }
      },
      onBatteryUpdated: (batteryPercent) async {
        final current = repository.getById(speaker.id) ?? connecting;
        final updated = current.copyWith(
          batteryLevel: batteryPercent,
          supportsBatteryService: true,
        );
        await repository.saveSpeaker(updated);
        onUpdate(updated);
      },
    );

    final gattMeta = await bleConnectionService.inspectStandardGattMetadata(
      speaker.id,
      services,
    );

    final driver = SpeakerProtocolRegistry.resolveFor(
      gattMeta.discoveredServiceUuids,
      speaker.transport,
    );

    final resolvedName = resolveBestSpeakerName(
      currentName: connecting.name,
      gattDeviceName: gattMeta.deviceName,
      manufacturerName: gattMeta.manufacturerName,
      modelNumber: gattMeta.modelNumber,
    );

    final connectedSpeaker = connecting.copyWith(
      name: resolvedName,
      speakerType: isPlaceholderName(connecting.name)
          ? _inferSpeakerType(resolvedName)
          : connecting.speakerType,
      connectionStatus: SpeakerConnectionStatus.connected,
      batteryLevel: gattMeta.batteryLevel ?? connecting.batteryLevel,
      manufacturer: gattMeta.manufacturerName ?? connecting.manufacturer,
      modelNumber: gattMeta.modelNumber ?? connecting.modelNumber,
      firmwareVersion: gattMeta.firmwareRevision ?? connecting.firmwareVersion,
      serviceUuids: gattMeta.discoveredServiceUuids,
      supportsBatteryService: gattMeta.batteryLevel != null,
      supportsGattVolume: gattMeta.supportsVolumeControlService,
      volumeLevel: gattMeta.volumePercent != null
          ? gattMeta.volumePercent! / 100.0
          : connecting.volumeLevel,
      isMuted: gattMeta.isMuted ?? connecting.isMuted,
      protocolId: driver.protocolId,
      lastConnectedAt: DateTime.now(),
      clearError: true,
    );

    await repository.saveSpeaker(connectedSpeaker);
    onUpdate(connectedSpeaker);
    return connectedSpeaker;
  }

  Future<SpeakerModel> disconnectBleSpeaker(SpeakerModel speaker) async {
    await bleConnectionService.disconnect(speaker.id);
    final updated = speaker.copyWith(
      connectionStatus: SpeakerConnectionStatus.disconnected,
      clearError: true,
    );
    await repository.saveSpeaker(updated);
    return updated;
  }

  Future<bool> setSpeakerGattVolume(
    SpeakerModel speaker,
    double normalizedVolume,
  ) async {
    if (!speaker.supportsGattVolume || !speaker.isConnected) return false;
    final percent = (normalizedVolume.clamp(0.0, 1.0) * 100).round();
    final ok = await bleConnectionService.writeLeAudioVolume(speaker.id, percent);
    if (ok) {
      await repository.saveSpeaker(
        speaker.copyWith(volumeLevel: normalizedVolume.clamp(0.0, 1.0)),
      );
    }
    return ok;
  }

  Future<List<ClassicAudioDevice>> fetchClassicAudioDevices() {
    return classicBluetoothService.getClassicAudioDevices();
  }

  Future<void> openOsBluetoothSettings() {
    return classicBluetoothService.openBluetoothSettings();
  }

  Future<SpeakerModel> renameSpeaker(SpeakerModel speaker, String newName) async {
    final trimmed = newName.trim();
    final updated = speaker.copyWith(
      customName: trimmed.isEmpty ? null : trimmed,
      clearCustomName: trimmed.isEmpty,
    );
    await repository.saveSpeaker(updated);
    return updated;
  }

  Future<SpeakerModel> updateSpeakerType(
    SpeakerModel speaker,
    SpeakerType type,
  ) async {
    final updated = speaker.copyWith(speakerType: type);
    await repository.saveSpeaker(updated);
    return updated;
  }

  Future<void> removeSpeaker(String id) async {
    await bleConnectionService.disconnect(id);
    await repository.removeSpeaker(id);
  }

  static bool isPlaceholderName(String? name) {
    final trimmed = name?.trim() ?? '';
    return trimmed.isEmpty ||
        trimmed == 'Unnamed BLE Device' ||
        trimmed == 'Bluetooth Speaker';
  }

  /// Prefers real hardware-reported names (GATT 0x2A00 / OS name) over placeholders,
  /// falling back to Device Information (0x2A29 manufacturer + 0x2A24 model) if needed.
  static String resolveBestSpeakerName({
    required String currentName,
    String? gattDeviceName,
    String? manufacturerName,
    String? modelNumber,
  }) {
    final gattTrimmed = gattDeviceName?.trim() ?? '';
    if (!isPlaceholderName(gattTrimmed)) {
      return gattTrimmed;
    }
    if (!isPlaceholderName(currentName)) {
      return currentName.trim();
    }
    final parts = [
      if (manufacturerName != null && manufacturerName.trim().isNotEmpty)
        manufacturerName.trim(),
      if (modelNumber != null && modelNumber.trim().isNotEmpty)
        modelNumber.trim(),
    ];
    if (parts.isNotEmpty) {
      return parts.join(' ');
    }
    return currentName;
  }

  SpeakerType _inferSpeakerType(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('soundbar') || lower.contains('bar')) {
      return SpeakerType.soundbar;
    }
    if (lower.contains('party') || lower.contains('tower')) {
      return SpeakerType.partyTower;
    }
    if (lower.contains('studio') || lower.contains('monitor')) {
      return SpeakerType.studio;
    }
    return SpeakerType.portable;
  }

  SpeakerType _typeFromCategory(String category, String name) {
    if (category == 'carAudio') return SpeakerType.soundbar;
    return _inferSpeakerType(name);
  }
}
