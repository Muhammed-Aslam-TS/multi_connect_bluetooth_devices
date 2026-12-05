import 'package:hive_ce/hive.dart';

import '../../../core/constants/app_constants.dart';
import '../models/speaker_group_model.dart';

/// Persistent Hive-backed storage for speaker groups.
class SpeakerGroupRepository {
  SpeakerGroupRepository({Box<Map<dynamic, dynamic>>? box})
      : _injectedBox = box;

  final Box<Map<dynamic, dynamic>>? _injectedBox;

  Box<Map<dynamic, dynamic>> get _box =>
      _injectedBox ??
      Hive.box<Map<dynamic, dynamic>>(AppConstants.groupsBoxName);

  List<SpeakerGroupModel> getAllGroups() {
    final groups = _box.values
        .map(SpeakerGroupModel.fromMap)
        .where((g) => g.id.isNotEmpty)
        .toList();
    groups.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return groups;
  }

  Future<void> saveGroup(SpeakerGroupModel group) async {
    await _box.put(group.id, group.toPersistenceMap());
  }

  Future<void> deleteGroup(String groupId) async {
    await _box.delete(groupId);
  }
}
