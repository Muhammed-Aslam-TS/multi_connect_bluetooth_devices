import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bluetooth/providers/bluetooth_providers.dart';
import '../../speakers/providers/speaker_provider.dart';
import '../models/audio_control_state.dart';
import '../services/audio_control_service.dart';

final audioControlServiceProvider = Provider<AudioControlService>((ref) {
  return AudioControlService(ref.watch(classicBluetoothServiceProvider));
});

/// Live state & controller for volume, hardware equalizer, presets, and media playback.
final audioControlProvider =
    NotifierProvider<AudioControlNotifier, AudioControlState>(
  AudioControlNotifier.new,
);

class AudioControlNotifier extends Notifier<AudioControlState> {
  StreamSubscription<Map<String, dynamic>>? _eventsSub;

  @override
  AudioControlState build() {
    final service = ref.watch(audioControlServiceProvider);

    _eventsSub?.cancel();
    _eventsSub = service.systemAudioEvents.listen((event) {
      final rawState = event['audioState'];
      if (rawState is Map) {
        state = AudioControlState.fromNativeMap(
          Map<String, dynamic>.from(rawState),
          currentPreset: state.selectedPreset,
          currentBassBias: state.bassBias,
          currentTrebleBias: state.trebleBias,
        );
      }
    });

    ref.onDispose(() {
      _eventsSub?.cancel();
    });

    Future.microtask(refresh);
    return const AudioControlState(isLoading: true);
  }

  AudioControlService get _service => ref.read(audioControlServiceProvider);

  Future<void> refresh() async {
    final latest = await _service.fetchAudioState(
      currentPreset: state.selectedPreset,
      currentBassBias: state.bassBias,
      currentTrebleBias: state.trebleBias,
    );
    state = latest.copyWith(isLoading: false);
  }

  Future<void> setVolume(double volume) async {
    final clamped = volume.clamp(0.0, 1.0);
    if (state.volumeWritable) {
      final ok = await _service.setSystemVolume(clamped);
      if (ok) {
        state = state.copyWith(volume: clamped, isMuted: clamped == 0.0);
      }
    }

    // Also write to any connected LE Audio Volume Control Service speaker.
    final speakers = ref.read(connectedSpeakersProvider);
    for (final speaker in speakers) {
      if (speaker.supportsGattVolume) {
        await ref
            .read(speakersProvider.notifier)
            .setSpeakerVolume(speaker.id, clamped);
      }
    }
  }

  Future<void> toggleMute() async {
    if (!state.volumeWritable) return;
    final nextMute = !state.isMuted;
    final ok = await _service.setSystemMute(nextMute);
    if (ok) {
      state = state.copyWith(isMuted: nextMute);
    }
  }

  Future<void> setEqualizerEnabled(bool enabled) async {
    if (!state.equalizerSupported) return;
    final ok = await _service.setEqualizerEnabled(enabled);
    if (ok) {
      state = state.copyWith(equalizerEnabled: enabled);
    }
  }

  Future<void> applyPreset(EqPreset preset) async {
    if (!state.equalizerSupported || state.bands.isEmpty) return;

    final curve = preset.normalizedCurve;
    final levels = _mapCurveToMillibels(
      curve: curve,
      bandCount: state.bands.length,
      minLevel: state.minBandLevel,
      maxLevel: state.maxBandLevel,
    );

    final ok = await _service.applyBandLevels(levels);
    if (!ok) return;

    if (state.bassBoostSupported) {
      final boostStrength = preset == EqPreset.bassBoost ? 650 : 0;
      await _service.setBassBoostStrength(boostStrength);
    }

    final updatedBands = [
      for (var i = 0; i < state.bands.length; i++)
        state.bands[i].copyWith(levelMillibels: levels[i]),
    ];
    state = state.copyWith(
      selectedPreset: preset,
      equalizerEnabled: true,
      bands: updatedBands,
      bassBias: preset == EqPreset.bassBoost ? 0.65 : 0.0,
      trebleBias: 0.0,
    );
  }

  Future<void> updateBand(int bandIndex, int levelMillibels) async {
    if (!state.equalizerSupported ||
        bandIndex < 0 ||
        bandIndex >= state.bands.length) {
      return;
    }

    final clamped =
        levelMillibels.clamp(state.minBandLevel, state.maxBandLevel);
    final updatedBands = [...state.bands];
    updatedBands[bandIndex] =
        updatedBands[bandIndex].copyWith(levelMillibels: clamped);

    final levels = updatedBands.map((b) => b.levelMillibels).toList();
    final ok = await _service.applyBandLevels(levels);
    if (ok) {
      state = state.copyWith(
        selectedPreset: EqPreset.custom,
        equalizerEnabled: true,
        bands: updatedBands,
      );
    }
  }

  Future<void> updateBassAdjustment(double normalizedBass) async {
    final clamped = normalizedBass.clamp(-1.0, 1.0);
    if (state.bassBoostSupported) {
      final strength = clamped > 0 ? (clamped * 1000).round() : 0;
      await _service.setBassBoostStrength(strength);
    }

    if (state.equalizerSupported && state.bands.isNotEmpty) {
      final level = _normalizedToMillibels(clamped);
      await updateBand(0, level);
    }
    state = state.copyWith(
      bassBias: clamped,
      selectedPreset: EqPreset.custom,
    );
  }

  Future<void> updateTrebleAdjustment(double normalizedTreble) async {
    final clamped = normalizedTreble.clamp(-1.0, 1.0);
    if (state.equalizerSupported && state.bands.isNotEmpty) {
      final lastIdx = state.bands.length - 1;
      final level = _normalizedToMillibels(clamped);
      await updateBand(lastIdx, level);
    }
    state = state.copyWith(
      trebleBias: clamped,
      selectedPreset: EqPreset.custom,
    );
  }

  Future<bool> sendMediaCommand(String action) {
    return _service.sendMediaCommand(action);
  }

  int _normalizedToMillibels(double value) {
    final halfSpan = (state.maxBandLevel - state.minBandLevel) / 2.0;
    final center = (state.maxBandLevel + state.minBandLevel) / 2.0;
    return (center + value * halfSpan)
        .round()
        .clamp(state.minBandLevel, state.maxBandLevel);
  }

  List<int> _mapCurveToMillibels({
    required List<double> curve,
    required int bandCount,
    required int minLevel,
    required int maxLevel,
  }) {
    final result = <int>[];
    final center = (maxLevel + minLevel) / 2.0;
    final halfSpan = (maxLevel - minLevel) / 2.0;
    for (var i = 0; i < bandCount; i++) {
      final curveIndex =
          ((i / (bandCount > 1 ? bandCount - 1 : 1)) * (curve.length - 1))
              .round()
              .clamp(0, curve.length - 1);
      final val = (center + curve[curveIndex] * halfSpan)
          .round()
          .clamp(minLevel, maxLevel);
      result.add(val);
    }
    return result;
  }
}
