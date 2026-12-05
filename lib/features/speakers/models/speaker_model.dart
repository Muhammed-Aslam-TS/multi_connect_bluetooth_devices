import '../../../shared/widgets/speaker_illustration.dart';

/// Transport technology used to communicate with a Bluetooth speaker.
enum SpeakerTransport {
  ble,
  classicA2dp,
  dualMode,
}

/// Live connection status of a speaker.
enum SpeakerConnectionStatus {
  disconnected,
  connecting,
  connected,
  disconnecting,
  error,
}

/// Device form-factor classification.
enum SpeakerType {
  portable,
  studio,
  soundbar,
  partyTower,
}

extension SpeakerTypeX on SpeakerType {
  String get displayName {
    switch (this) {
      case SpeakerType.portable:
        return 'Portable Speaker';
      case SpeakerType.studio:
        return 'Studio / Bookshelf';
      case SpeakerType.soundbar:
        return 'Soundbar';
      case SpeakerType.partyTower:
        return 'Party Tower';
    }
  }

  SpeakerFormFactor get formFactor {
    switch (this) {
      case SpeakerType.portable:
        return SpeakerFormFactor.portable;
      case SpeakerType.studio:
        return SpeakerFormFactor.studio;
      case SpeakerType.soundbar:
        return SpeakerFormFactor.soundbar;
      case SpeakerType.partyTower:
        return SpeakerFormFactor.partyTower;
    }
  }
}

/// Core domain model representing a saved or connected Bluetooth speaker.
class SpeakerModel {
  const SpeakerModel({
    required this.id,
    required this.name,
    this.customName,
    required this.transport,
    this.speakerType = SpeakerType.portable,
    this.connectionStatus = SpeakerConnectionStatus.disconnected,
    this.batteryLevel,
    this.rssi,
    this.manufacturer,
    this.modelNumber,
    this.firmwareVersion,
    this.serviceUuids = const [],
    this.supportsGattVolume = false,
    this.supportsBatteryService = false,
    this.isActiveAudioRoute = false,
    this.protocolId = 'generic_ble',
    this.volumeLevel,
    this.isMuted = false,
    this.lastConnectedAt,
    this.lastError,
  });

  factory SpeakerModel.fromMap(Map<dynamic, dynamic> map) {
    return SpeakerModel(
      id: (map['id'] as String?) ?? '',
      name: (map['name'] as String?) ?? 'Bluetooth Speaker',
      customName: map['customName'] as String?,
      transport: SpeakerTransport.values.firstWhere(
        (t) => t.name == map['transport'],
        orElse: () => SpeakerTransport.ble,
      ),
      speakerType: SpeakerType.values.firstWhere(
        (t) => t.name == map['speakerType'],
        orElse: () => SpeakerType.portable,
      ),
      // Connection state is always hydrated live, never assumed connected from disk.
      connectionStatus: SpeakerConnectionStatus.disconnected,
      batteryLevel: map['batteryLevel'] as int?,
      rssi: map['rssi'] as int?,
      manufacturer: map['manufacturer'] as String?,
      modelNumber: map['modelNumber'] as String?,
      firmwareVersion: map['firmwareVersion'] as String?,
      serviceUuids: (map['serviceUuids'] as List<dynamic>?)
              ?.whereType<String>()
              .toList(growable: false) ??
          const [],
      supportsGattVolume: (map['supportsGattVolume'] as bool?) ?? false,
      supportsBatteryService: (map['supportsBatteryService'] as bool?) ?? false,
      isActiveAudioRoute: false,
      protocolId: (map['protocolId'] as String?) ?? 'generic_ble',
      volumeLevel: (map['volumeLevel'] as num?)?.toDouble(),
      isMuted: (map['isMuted'] as bool?) ?? false,
      lastConnectedAt: map['lastConnectedAt'] != null
          ? DateTime.tryParse(map['lastConnectedAt'] as String)
          : null,
      lastError: null,
    );
  }

  /// Platform device identifier (MAC address on Android, UUID on iOS).
  final String id;
  final String name;
  final String? customName;
  final SpeakerTransport transport;
  final SpeakerType speakerType;
  final SpeakerConnectionStatus connectionStatus;
  final int? batteryLevel;
  final int? rssi;
  final String? manufacturer;
  final String? modelNumber;
  final String? firmwareVersion;
  final List<String> serviceUuids;
  final bool supportsGattVolume;
  final bool supportsBatteryService;
  final bool isActiveAudioRoute;
  final String protocolId;
  final double? volumeLevel;
  final bool isMuted;
  final DateTime? lastConnectedAt;
  final String? lastError;

  String get displayName =>
      (customName != null && customName!.trim().isNotEmpty)
          ? customName!.trim()
          : name;

  bool get isConnected =>
      connectionStatus == SpeakerConnectionStatus.connected;

  bool get isConnecting =>
      connectionStatus == SpeakerConnectionStatus.connecting;

  Map<String, dynamic> toPersistenceMap() {
    return {
      'id': id,
      'name': name,
      'customName': customName,
      'transport': transport.name,
      'speakerType': speakerType.name,
      'batteryLevel': batteryLevel,
      'rssi': rssi,
      'manufacturer': manufacturer,
      'modelNumber': modelNumber,
      'firmwareVersion': firmwareVersion,
      'serviceUuids': serviceUuids,
      'supportsGattVolume': supportsGattVolume,
      'supportsBatteryService': supportsBatteryService,
      'protocolId': protocolId,
      'volumeLevel': volumeLevel,
      'isMuted': isMuted,
      'lastConnectedAt': lastConnectedAt?.toIso8601String(),
    };
  }

  SpeakerModel copyWith({
    String? id,
    String? name,
    String? customName,
    bool clearCustomName = false,
    SpeakerTransport? transport,
    SpeakerType? speakerType,
    SpeakerConnectionStatus? connectionStatus,
    int? batteryLevel,
    bool clearBattery = false,
    int? rssi,
    String? manufacturer,
    String? modelNumber,
    String? firmwareVersion,
    List<String>? serviceUuids,
    bool? supportsGattVolume,
    bool? supportsBatteryService,
    bool? isActiveAudioRoute,
    String? protocolId,
    double? volumeLevel,
    bool? isMuted,
    DateTime? lastConnectedAt,
    String? lastError,
    bool clearError = false,
  }) {
    return SpeakerModel(
      id: id ?? this.id,
      name: name ?? this.name,
      customName: clearCustomName ? null : (customName ?? this.customName),
      transport: transport ?? this.transport,
      speakerType: speakerType ?? this.speakerType,
      connectionStatus: connectionStatus ?? this.connectionStatus,
      batteryLevel: clearBattery ? null : (batteryLevel ?? this.batteryLevel),
      rssi: rssi ?? this.rssi,
      manufacturer: manufacturer ?? this.manufacturer,
      modelNumber: modelNumber ?? this.modelNumber,
      firmwareVersion: firmwareVersion ?? this.firmwareVersion,
      serviceUuids: serviceUuids ?? this.serviceUuids,
      supportsGattVolume: supportsGattVolume ?? this.supportsGattVolume,
      supportsBatteryService:
          supportsBatteryService ?? this.supportsBatteryService,
      isActiveAudioRoute: isActiveAudioRoute ?? this.isActiveAudioRoute,
      protocolId: protocolId ?? this.protocolId,
      volumeLevel: volumeLevel ?? this.volumeLevel,
      isMuted: isMuted ?? this.isMuted,
      lastConnectedAt: lastConnectedAt ?? this.lastConnectedAt,
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }
}
