import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bluetooth/models/classic_audio_device.dart';
import '../../bluetooth/models/discovered_device.dart';
import '../../bluetooth/providers/bluetooth_providers.dart';
import '../models/speaker_model.dart';
import '../repositories/speaker_repository.dart';
import '../speaker_manager.dart';

final speakerRepositoryProvider = Provider<SpeakerRepository>((ref) {
  return SpeakerRepository();
});

final speakerManagerProvider = Provider<SpeakerManager>((ref) {
  return SpeakerManager(
    repository: ref.watch(speakerRepositoryProvider),
    bleConnectionService: ref.watch(bleConnectionServiceProvider),
    classicBluetoothService: ref.watch(classicBluetoothServiceProvider),
  );
});

/// Manages saved speakers, live connection states, and Classic Bluetooth sync.
final speakersProvider =
    NotifierProvider<SpeakersNotifier, List<SpeakerModel>>(SpeakersNotifier.new);

class SpeakersNotifier extends Notifier<List<SpeakerModel>> {
  @override
  List<SpeakerModel> build() {
    final manager = ref.read(speakerManagerProvider);
    final saved = manager.loadSavedSpeakers();

    // Refresh Classic Bluetooth connection states asynchronously when available.
    Future.microtask(syncClassicDevices);
    return saved;
  }

  SpeakerManager get _manager => ref.read(speakerManagerProvider);

  void _upsertInState(SpeakerModel speaker) {
    final index = state.indexWhere((s) => s.id == speaker.id);
    if (index == -1) {
      state = [speaker, ...state];
    } else {
      final copy = [...state];
      copy[index] = speaker;
      state = copy;
    }
  }

  Future<void> syncClassicDevices() async {
    try {
      final classicDevices = await _manager.fetchClassicAudioDevices();
      if (classicDevices.isEmpty) return;

      final Map<String, ClassicAudioDevice> classicById = {
        for (final d in classicDevices) d.id: d,
      };

      final updatedList = [...state];
      for (var i = 0; i < updatedList.length; i++) {
        final s = updatedList[i];
        final match = classicById[s.id];
        if (match != null) {
          updatedList[i] = s.copyWith(
            connectionStatus: match.isConnected
                ? SpeakerConnectionStatus.connected
                : SpeakerConnectionStatus.disconnected,
            isActiveAudioRoute: match.isActiveAudioRoute,
            lastConnectedAt:
                match.isConnected ? DateTime.now() : s.lastConnectedAt,
          );
        } else if (s.transport == SpeakerTransport.classicA2dp) {
          updatedList[i] = s.copyWith(
            connectionStatus: SpeakerConnectionStatus.disconnected,
            isActiveAudioRoute: false,
          );
        }
      }
      state = updatedList;
    } catch (_) {
      // Permission might not be granted yet; fail silently until user requests scan.
    }
  }

  Future<SpeakerModel> connectDiscoveredBleDevice(DiscoveredDevice device) async {
    final saved = await _manager.saveDiscoveredBleSpeaker(device);
    _upsertInState(saved);
    return connectSpeaker(saved.id);
  }

  Future<SpeakerModel> importClassicDevice(ClassicAudioDevice device) async {
    final saved = await _manager.saveClassicDevice(device);
    _upsertInState(saved);
    return saved;
  }

  Future<SpeakerModel> connectSpeaker(String speakerId) async {
    final speaker = state.firstWhere((s) => s.id == speakerId);
    if (speaker.transport == SpeakerTransport.classicA2dp) {
      await _manager.openOsBluetoothSettings();
      return speaker;
    }

    try {
      final connected = await _manager.connectBleSpeaker(
        speaker,
        onUpdate: _upsertInState,
      );
      return connected;
    } catch (e) {
      final failed = speaker.copyWith(
        connectionStatus: SpeakerConnectionStatus.error,
        lastError: e.toString(),
      );
      _upsertInState(failed);
      rethrow;
    }
  }

  Future<void> disconnectSpeaker(String speakerId) async {
    final index = state.indexWhere((s) => s.id == speakerId);
    if (index == -1) return;
    final speaker = state[index];

    if (speaker.transport == SpeakerTransport.classicA2dp) {
      await _manager.openOsBluetoothSettings();
      return;
    }

    final disconnected = await _manager.disconnectBleSpeaker(speaker);
    _upsertInState(disconnected);
  }

  Future<void> renameSpeaker(String speakerId, String newName) async {
    final index = state.indexWhere((s) => s.id == speakerId);
    if (index == -1) return;
    final updated = await _manager.renameSpeaker(state[index], newName);
    _upsertInState(updated);
  }

  Future<void> changeSpeakerType(String speakerId, SpeakerType type) async {
    final index = state.indexWhere((s) => s.id == speakerId);
    if (index == -1) return;
    final updated = await _manager.updateSpeakerType(state[index], type);
    _upsertInState(updated);
  }

  Future<bool> setSpeakerVolume(String speakerId, double volume) async {
    final index = state.indexWhere((s) => s.id == speakerId);
    if (index == -1) return false;
    final speaker = state[index];
    final ok = await _manager.setSpeakerGattVolume(speaker, volume);
    if (ok) {
      _upsertInState(speaker.copyWith(volumeLevel: volume.clamp(0.0, 1.0)));
    }
    return ok;
  }

  Future<void> removeSpeaker(String speakerId) async {
    await _manager.removeSpeaker(speakerId);
    state = state.where((s) => s.id != speakerId).toList();
  }
}

/// Convenience derived providers.
final connectedSpeakersProvider = Provider<List<SpeakerModel>>((ref) {
  return ref
      .watch(speakersProvider)
      .where((s) => s.isConnected)
      .toList(growable: false);
});

final speakerByIdProvider = Provider.family<SpeakerModel?, String>((ref, id) {
  final speakers = ref.watch(speakersProvider);
  for (final s in speakers) {
    if (s.id == id) return s;
  }
  return null;
});
