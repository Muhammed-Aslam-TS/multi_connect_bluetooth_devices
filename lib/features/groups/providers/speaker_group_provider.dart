import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../speakers/providers/speaker_provider.dart';
import '../models/speaker_group_model.dart';
import '../repositories/speaker_group_repository.dart';

final speakerGroupRepositoryProvider = Provider<SpeakerGroupRepository>((ref) {
  return SpeakerGroupRepository();
});

/// Manages multi-speaker groups, party mode flags, and speaker membership.
final speakerGroupsProvider =
    NotifierProvider<SpeakerGroupsNotifier, List<SpeakerGroupModel>>(
  SpeakerGroupsNotifier.new,
);

class SpeakerGroupsNotifier extends Notifier<List<SpeakerGroupModel>> {
  @override
  List<SpeakerGroupModel> build() {
    return ref.read(speakerGroupRepositoryProvider).getAllGroups();
  }

  SpeakerGroupRepository get _repo => ref.read(speakerGroupRepositoryProvider);

  Future<SpeakerGroupModel> createGroup({
    required String name,
    required List<String> speakerIds,
    bool isPartyMode = false,
  }) async {
    final group = SpeakerGroupModel(
      id: 'grp_${DateTime.now().microsecondsSinceEpoch}',
      name: name.trim().isEmpty ? 'Speaker Group' : name.trim(),
      speakerIds: speakerIds.toSet().toList(growable: false),
      isPartyMode: isPartyMode,
      createdAt: DateTime.now(),
    );
    await _repo.saveGroup(group);
    state = [group, ...state];
    return group;
  }

  Future<void> renameGroup(String groupId, String newName) async {
    final trimmed = newName.trim();
    if (trimmed.isEmpty) return;
    final idx = state.indexWhere((g) => g.id == groupId);
    if (idx == -1) return;
    final updated = state[idx].copyWith(name: trimmed);
    await _repo.saveGroup(updated);
    final copy = [...state];
    copy[idx] = updated;
    state = copy;
  }

  Future<void> addSpeakerToGroup(String groupId, String speakerId) async {
    final idx = state.indexWhere((g) => g.id == groupId);
    if (idx == -1) return;
    final current = state[idx];
    if (current.speakerIds.contains(speakerId)) return;
    final updated = current.copyWith(
      speakerIds: [...current.speakerIds, speakerId],
    );
    await _repo.saveGroup(updated);
    final copy = [...state];
    copy[idx] = updated;
    state = copy;
  }

  Future<void> removeSpeakerFromGroup(String groupId, String speakerId) async {
    final idx = state.indexWhere((g) => g.id == groupId);
    if (idx == -1) return;
    final current = state[idx];
    final updated = current.copyWith(
      speakerIds: current.speakerIds.where((id) => id != speakerId).toList(),
    );
    await _repo.saveGroup(updated);
    final copy = [...state];
    copy[idx] = updated;
    state = copy;
  }

  Future<void> togglePartyMode(String groupId, bool enabled) async {
    final idx = state.indexWhere((g) => g.id == groupId);
    if (idx == -1) return;
    final updated = state[idx].copyWith(isPartyMode: enabled);
    await _repo.saveGroup(updated);
    final copy = [...state];
    copy[idx] = updated;
    state = copy;
  }

  Future<void> connectGroupSpeakers(String groupId) async {
    final idx = state.indexWhere((g) => g.id == groupId);
    if (idx == -1) return;
    final group = state[idx];
    final speakersNotifier = ref.read(speakersProvider.notifier);
    final allSpeakers = ref.read(speakersProvider);

    for (final id in group.speakerIds) {
      final exists = allSpeakers.any((s) => s.id == id);
      if (exists) {
        try {
          await speakersNotifier.connectSpeaker(id);
        } catch (_) {
          // Continue attempting remaining speakers in group.
        }
      }
    }
  }

  Future<void> deleteGroup(String groupId) async {
    await _repo.deleteGroup(groupId);
    state = state.where((g) => g.id != groupId).toList();
  }
}
