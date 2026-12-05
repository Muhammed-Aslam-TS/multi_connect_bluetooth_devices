import 'package:hive_ce/hive.dart';

import '../../../core/constants/app_constants.dart';
import '../models/speaker_model.dart';

/// Persistent Hive-backed storage for saved speakers and connection history.
class SpeakerRepository {
  SpeakerRepository({Box<Map<dynamic, dynamic>>? box}) : _injectedBox = box;

  final Box<Map<dynamic, dynamic>>? _injectedBox;

  Box<Map<dynamic, dynamic>> get _box =>
      _injectedBox ?? Hive.box<Map<dynamic, dynamic>>(AppConstants.speakersBoxName);

  List<SpeakerModel> getAllSpeakers() {
    final list = _box.values
        .map(SpeakerModel.fromMap)
        .where((s) => s.id.isNotEmpty)
        .toList();
    list.sort((a, b) {
      final aDate = a.lastConnectedAt;
      final bDate = b.lastConnectedAt;
      if (aDate != null && bDate != null) return bDate.compareTo(aDate);
      if (aDate != null) return -1;
      if (bDate != null) return 1;
      return a.displayName.compareTo(b.displayName);
    });
    return list;
  }

  SpeakerModel? getById(String id) {
    final raw = _box.get(id);
    if (raw == null) return null;
    return SpeakerModel.fromMap(raw);
  }

  Future<void> saveSpeaker(SpeakerModel speaker) async {
    await _box.put(speaker.id, speaker.toPersistenceMap());
  }

  Future<void> removeSpeaker(String id) async {
    await _box.delete(id);
  }
}
