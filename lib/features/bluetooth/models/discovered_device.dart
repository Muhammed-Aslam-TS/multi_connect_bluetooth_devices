import '../../../core/constants/gatt_uuids.dart';

/// Represents a real BLE peripheral discovered during scanning.
class DiscoveredDevice {
  const DiscoveredDevice({
    required this.id,
    required this.name,
    required this.rssi,
    required this.serviceUuids,
    required this.connectable,
    required this.lastSeen,
    this.manufacturerIds = const [],
    this.isConnected = false,
  });

  /// Platform device identifier (MAC address on Android, UUID on iOS).
  final String id;
  final String name;
  final int rssi;
  final List<String> serviceUuids;
  final bool connectable;
  final DateTime lastSeen;
  final List<int> manufacturerIds;
  final bool isConnected;

  bool get hasKnownAudioService {
    for (final advertised in serviceUuids) {
      for (final known in GattUuids.audioServiceUuids) {
        if (GattUuids.matchesUuid(advertised, known)) {
          return true;
        }
      }
    }
    return false;
  }

  /// Heuristic compatibility indicator based on advertised GATT audio/battery UUIDs
  /// or recognized speaker naming. Never claims guaranteed proprietary protocol control.
  bool get isCompatibleCandidate {
    if (hasKnownAudioService) return true;
    final lower = name.toLowerCase();
    const keywords = [
      'speaker',
      'soundbar',
      'audio',
      'boom',
      'jbl',
      'sony',
      'bose',
      'marshall',
      'sonos',
      'anker',
      'soundcore',
      'ue ',
      'megaboom',
      'flip',
      'charge',
      'pulse',
      'srs-',
      'harman',
      'klipsch',
      'bang',
      'beats',
      'pill',
      'srs',
    ];
    return keywords.any(lower.contains);
  }

  String get displayName => name.trim().isEmpty ? 'Unnamed BLE Device' : name;

  DiscoveredDevice copyWith({
    String? id,
    String? name,
    int? rssi,
    List<String>? serviceUuids,
    bool? connectable,
    DateTime? lastSeen,
    List<int>? manufacturerIds,
    bool? isConnected,
  }) {
    return DiscoveredDevice(
      id: id ?? this.id,
      name: name ?? this.name,
      rssi: rssi ?? this.rssi,
      serviceUuids: serviceUuids ?? this.serviceUuids,
      connectable: connectable ?? this.connectable,
      lastSeen: lastSeen ?? this.lastSeen,
      manufacturerIds: manufacturerIds ?? this.manufacturerIds,
      isConnected: isConnected ?? this.isConnected,
    );
  }
}
