import '../../bluetooth/services/classic_bluetooth_service.dart';
import '../models/audio_control_state.dart';

/// Executes real OS audio adjustments (Android AudioManager/Equalizer, iOS AVAudioSession)
/// without simulating unsupported hardware changes.
class AudioControlService {
  const AudioControlService(this._classicService);

  final ClassicBluetoothService _classicService;

  Stream<Map<String, dynamic>> get systemAudioEvents =>
      _classicService.systemAudioEvents;

  Future<AudioControlState> fetchAudioState({
    EqPreset? currentPreset,
    double? currentBassBias,
    double? currentTrebleBias,
  }) async {
    final map = await _classicService.getAudioState();
    if (map.isEmpty) {
      return const AudioControlState(
        multiStreamTechnology: 'Platform audio bridge unavailable on this target',
      );
    }
    return AudioControlState.fromNativeMap(
      map,
      currentPreset: currentPreset,
      currentBassBias: currentBassBias,
      currentTrebleBias: currentTrebleBias,
    );
  }

  Future<bool> setSystemVolume(double volume) =>
      _classicService.setVolume(volume);

  Future<bool> setSystemMute(bool muted) => _classicService.setMute(muted);

  Future<bool> setEqualizerEnabled(bool enabled) =>
      _classicService.setEqualizerEnabled(enabled);

  Future<bool> applyBandLevels(List<int> levelsMillibels) =>
      _classicService.setEqualizerBands(levelsMillibels);

  Future<bool> setBassBoostStrength(int strength) =>
      _classicService.setBassBoost(strength);

  Future<bool> sendMediaCommand(String action) =>
      _classicService.sendMediaKey(action);
}
