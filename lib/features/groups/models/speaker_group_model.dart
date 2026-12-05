/// Multi-speaker group configuration and synchronization mode.
enum GroupSyncMode {
  independent,
  leAudioAuracast,
  manufacturerProtocol,
}

class SpeakerGroupModel {
  const SpeakerGroupModel({
    required this.id,
    required this.name,
    required this.speakerIds,
    this.isPartyMode = false,
    this.syncMode = GroupSyncMode.independent,
    required this.createdAt,
  });

  factory SpeakerGroupModel.fromMap(Map<dynamic, dynamic> map) {
    return SpeakerGroupModel(
      id: (map['id'] as String?) ?? '',
      name: (map['name'] as String?) ?? 'Speaker Group',
      speakerIds: (map['speakerIds'] as List<dynamic>?)
              ?.whereType<String>()
              .toList(growable: false) ??
          const [],
      isPartyMode: (map['isPartyMode'] as bool?) ?? false,
      syncMode: GroupSyncMode.values.firstWhere(
        (m) => m.name == map['syncMode'],
        orElse: () => GroupSyncMode.independent,
      ),
      createdAt: DateTime.tryParse((map['createdAt'] as String?) ?? '') ??
          DateTime.now(),
    );
  }

  final String id;
  final String name;
  final List<String> speakerIds;
  final bool isPartyMode;
  final GroupSyncMode syncMode;
  final DateTime createdAt;

  Map<String, dynamic> toPersistenceMap() {
    return {
      'id': id,
      'name': name,
      'speakerIds': speakerIds,
      'isPartyMode': isPartyMode,
      'syncMode': syncMode.name,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  SpeakerGroupModel copyWith({
    String? id,
    String? name,
    List<String>? speakerIds,
    bool? isPartyMode,
    GroupSyncMode? syncMode,
    DateTime? createdAt,
  }) {
    return SpeakerGroupModel(
      id: id ?? this.id,
      name: name ?? this.name,
      speakerIds: speakerIds ?? this.speakerIds,
      isPartyMode: isPartyMode ?? this.isPartyMode,
      syncMode: syncMode ?? this.syncMode,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
