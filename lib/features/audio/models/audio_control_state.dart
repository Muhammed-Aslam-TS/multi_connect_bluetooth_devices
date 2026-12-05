/// Equalizer presets requested by SonicSync audio controls.
enum EqPreset {
  normal,
  bassBoost,
  rock,
  pop,
  classical,
  jazz,
  custom,
}

extension EqPresetX on EqPreset {
  String get label {
    switch (this) {
      case EqPreset.normal:
        return 'Normal';
      case EqPreset.bassBoost:
        return 'Bass Boost';
      case EqPreset.rock:
        return 'Rock';
      case EqPreset.pop:
        return 'Pop';
      case EqPreset.classical:
        return 'Classical';
      case EqPreset.jazz:
        return 'Jazz';
      case EqPreset.custom:
        return 'Custom';
    }
  }

  /// Normalized 5-band curve in [-1.0, 1.0] mapped to device min..max millibels.
  List<double> get normalizedCurve {
    switch (this) {
      case EqPreset.normal:
        return const [0.0, 0.0, 0.0, 0.0, 0.0];
      case EqPreset.bassBoost:
        return const [0.80, 0.55, 0.10, 0.05, 0.15];
      case EqPreset.rock:
        return const [0.55, 0.25, -0.15, 0.35, 0.60];
      case EqPreset.pop:
        return const [-0.10, 0.30, 0.55, 0.30, -0.10];
      case EqPreset.classical:
        return const [0.45, 0.25, -0.10, 0.25, 0.50];
      case EqPreset.jazz:
        return const [0.35, 0.15, 0.30, 0.20, 0.40];
      case EqPreset.custom:
        return const [0.0, 0.0, 0.0, 0.0, 0.0];
    }
  }
}

class EqualizerBand {
  const EqualizerBand({
    required this.index,
    required this.centerFreqHz,
    required this.levelMillibels,
  });

  final int index;
  final int centerFreqHz;
  final int levelMillibels;

  String get frequencyLabel {
    if (centerFreqHz >= 1000) {
      final khz = centerFreqHz / 1000.0;
      return '${khz % 1 == 0 ? khz.toInt() : khz.toStringAsFixed(1)}kHz';
    }
    return '${centerFreqHz}Hz';
  }

  EqualizerBand copyWith({int? levelMillibels}) {
    return EqualizerBand(
      index: index,
      centerFreqHz: centerFreqHz,
      levelMillibels: levelMillibels ?? this.levelMillibels,
    );
  }
}

class ActiveAudioOutput {
  const ActiveAudioOutput({
    required this.name,
    required this.transport,
    this.address,
  });

  final String name;
  final String transport;
  final String? address;

  bool get isBluetooth => transport.startsWith('bluetooth');
}

/// Complete real-time audio capability & control state reported by the OS + connected speakers.
class AudioControlState {
  const AudioControlState({
    this.platform = 'unknown',
    this.volume = 0.5,
    this.volumeWritable = false,
    this.isMuted = false,
    this.equalizerSupported = false,
    this.equalizerEnabled = false,
    this.minBandLevel = -1500,
    this.maxBandLevel = 1500,
    this.bands = const [],
    this.bassBoostSupported = false,
    this.bassBoostStrength = 0,
    this.trebleBias = 0.0,
    this.bassBias = 0.0,
    this.selectedPreset = EqPreset.normal,
    this.mediaControlsSupported = false,
    this.multiStreamAudioSupported = false,
    this.multiStreamTechnology = 'Checking hardware audio capabilities...',
    this.activeOutputs = const [],
    this.isLoading = false,
  });

  factory AudioControlState.fromNativeMap(
    Map<String, dynamic> map, {
    EqPreset? currentPreset,
    double? currentBassBias,
    double? currentTrebleBias,
  }) {
    final rawBands = (map['bands'] as List<dynamic>?) ?? const [];
    final parsedBands = rawBands
        .whereType<Map<Object?, Object?>>()
        .map(
          (b) => EqualizerBand(
            index: (b['index'] as int?) ?? 0,
            centerFreqHz: (b['centerFreqHz'] as int?) ?? 0,
            levelMillibels: (b['levelMillibels'] as int?) ?? 0,
          ),
        )
        .toList(growable: false);

    final rawOutputs = (map['activeOutputs'] as List<dynamic>?) ?? const [];
    final parsedOutputs = rawOutputs
        .whereType<Map<Object?, Object?>>()
        .map(
          (o) => ActiveAudioOutput(
            name: (o['name'] as String?) ?? 'Audio Output',
            transport: (o['transport'] as String?) ?? 'other',
            address: o['address'] as String?,
          ),
        )
        .toList(growable: false);

    return AudioControlState(
      platform: (map['platform'] as String?) ?? 'unknown',
      volume: ((map['volume'] as num?)?.toDouble() ?? 0.5).clamp(0.0, 1.0),
      volumeWritable: (map['volumeWritable'] as bool?) ?? false,
      isMuted: (map['isMuted'] as bool?) ?? false,
      equalizerSupported: (map['equalizerSupported'] as bool?) ?? false,
      equalizerEnabled: (map['equalizerEnabled'] as bool?) ?? false,
      minBandLevel: (map['minBandLevel'] as int?) ?? -1500,
      maxBandLevel: (map['maxBandLevel'] as int?) ?? 1500,
      bands: parsedBands,
      bassBoostSupported: (map['bassBoostSupported'] as bool?) ?? false,
      bassBoostStrength: (map['bassBoostStrength'] as int?) ?? 0,
      selectedPreset: currentPreset ?? EqPreset.normal,
      bassBias: currentBassBias ?? 0.0,
      trebleBias: currentTrebleBias ?? 0.0,
      mediaControlsSupported: (map['mediaControlsSupported'] as bool?) ?? false,
      multiStreamAudioSupported:
          (map['multiStreamAudioSupported'] as bool?) ?? false,
      multiStreamTechnology: (map['multiStreamTechnology'] as String?) ??
          'Standard single-sink Bluetooth routing',
      activeOutputs: parsedOutputs,
    );
  }

  final String platform;
  final double volume;
  final bool volumeWritable;
  final bool isMuted;
  final bool equalizerSupported;
  final bool equalizerEnabled;
  final int minBandLevel;
  final int maxBandLevel;
  final List<EqualizerBand> bands;
  final bool bassBoostSupported;
  final int bassBoostStrength;
  final double bassBias;
  final double trebleBias;
  final EqPreset selectedPreset;
  final bool mediaControlsSupported;
  final bool multiStreamAudioSupported;
  final String multiStreamTechnology;
  final List<ActiveAudioOutput> activeOutputs;
  final bool isLoading;

  AudioControlState copyWith({
    String? platform,
    double? volume,
    bool? volumeWritable,
    bool? isMuted,
    bool? equalizerSupported,
    bool? equalizerEnabled,
    int? minBandLevel,
    int? maxBandLevel,
    List<EqualizerBand>? bands,
    bool? bassBoostSupported,
    int? bassBoostStrength,
    double? bassBias,
    double? trebleBias,
    EqPreset? selectedPreset,
    bool? mediaControlsSupported,
    bool? multiStreamAudioSupported,
    String? multiStreamTechnology,
    List<ActiveAudioOutput>? activeOutputs,
    bool? isLoading,
  }) {
    return AudioControlState(
      platform: platform ?? this.platform,
      volume: volume ?? this.volume,
      volumeWritable: volumeWritable ?? this.volumeWritable,
      isMuted: isMuted ?? this.isMuted,
      equalizerSupported: equalizerSupported ?? this.equalizerSupported,
      equalizerEnabled: equalizerEnabled ?? this.equalizerEnabled,
      minBandLevel: minBandLevel ?? this.minBandLevel,
      maxBandLevel: maxBandLevel ?? this.maxBandLevel,
      bands: bands ?? this.bands,
      bassBoostSupported: bassBoostSupported ?? this.bassBoostSupported,
      bassBoostStrength: bassBoostStrength ?? this.bassBoostStrength,
      bassBias: bassBias ?? this.bassBias,
      trebleBias: trebleBias ?? this.trebleBias,
      selectedPreset: selectedPreset ?? this.selectedPreset,
      mediaControlsSupported:
          mediaControlsSupported ?? this.mediaControlsSupported,
      multiStreamAudioSupported:
          multiStreamAudioSupported ?? this.multiStreamAudioSupported,
      multiStreamTechnology:
          multiStreamTechnology ?? this.multiStreamTechnology,
      activeOutputs: activeOutputs ?? this.activeOutputs,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}
