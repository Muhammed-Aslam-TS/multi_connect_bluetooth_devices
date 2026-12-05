import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../shared/widgets/glass_card.dart';
import '../../../shared/widgets/rename_value_dialog.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../audio/providers/audio_control_provider.dart';
import '../../speakers/models/speaker_model.dart';
import '../../speakers/providers/speaker_provider.dart';
import '../models/speaker_group_model.dart';
import '../providers/speaker_group_provider.dart';

/// Multi-speaker group management & Party Mode interface with honest reporting
/// of underlying audio synchronization capabilities.
class GroupsScreen extends ConsumerWidget {
  const GroupsScreen({super.key});

  Future<void> _showCreateGroupSheet(
    BuildContext context,
    WidgetRef ref,
    List<SpeakerModel> savedSpeakers,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.cardBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _CreateGroupSheet(savedSpeakers: savedSpeakers),
    );
  }

  Future<void> _showRenameGroupDialog(
    BuildContext context,
    WidgetRef ref,
    SpeakerGroupModel group,
  ) async {
    final newName = await RenameValueDialog.show(
      context,
      title: 'Rename Group',
      labelText: 'Group Name',
      initialValue: group.name,
    );
    if (newName != null && newName.trim().isNotEmpty) {
      await ref
          .read(speakerGroupsProvider.notifier)
          .renameGroup(group.id, newName);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groups = ref.watch(speakerGroupsProvider);
    final speakers = ref.watch(speakersProvider);
    final audioState = ref.watch(audioControlProvider);

    final speakerById = {for (final s in speakers) s.id: s};

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Speaker Groups'),
        actions: [
          IconButton(
            tooltip: 'Create Group',
            onPressed: () => _showCreateGroupSheet(context, ref, speakers),
            icon: const Icon(Icons.add_rounded, color: AppColors.primaryCyan),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
          children: [
            // Honest hardware multi-speaker sync banner
            GlassCard(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    audioState.multiStreamAudioSupported
                        ? Icons.surround_sound_rounded
                        : Icons.info_outline_rounded,
                    color: audioState.multiStreamAudioSupported
                        ? AppColors.success
                        : AppColors.secondaryPurple,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          audioState.multiStreamAudioSupported
                              ? 'Multi-Stream Audio Supported'
                              : 'Multi-Speaker Sync Capability',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontSize: 14,
                              ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          audioState.multiStreamAudioSupported
                              ? '${audioState.multiStreamTechnology} is available on this device.'
                              : '${audioState.multiStreamTechnology}. Simultaneous multi-speaker audio requires LE Audio Auracast, OEM Dual Audio, or dedicated manufacturer speaker-link firmware.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            if (groups.isEmpty)
              GlassCard(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const Icon(
                      Icons.speaker_group_rounded,
                      size: 40,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'No Speaker Groups Created',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Combine multiple saved speakers into a group for quick connections, Party Mode organization, and independent speaker controls.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 18),
                    ElevatedButton.icon(
                      onPressed: speakers.isEmpty
                          ? () => context.go('/discover')
                          : () =>
                              _showCreateGroupSheet(context, ref, speakers),
                      icon: Icon(
                        speakers.isEmpty
                            ? Icons.radar_rounded
                            : Icons.add_rounded,
                      ),
                      label: Text(
                        speakers.isEmpty
                            ? 'Find Speakers First'
                            : 'Create First Group',
                      ),
                    ),
                  ],
                ),
              )
            else
              ...groups.map((group) {
                final memberSpeakers = group.speakerIds
                    .map((id) => speakerById[id])
                    .whereType<SpeakerModel>()
                    .toList();
                final connectedMembers =
                    memberSpeakers.where((s) => s.isConnected).length;
                final syncTrulyActive = group.isPartyMode &&
                    connectedMembers >= 2 &&
                    audioState.multiStreamAudioSupported;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: GlassCard(
                    highlighted: group.isPartyMode && connectedMembers > 0,
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    group.name,
                                    style:
                                        Theme.of(context).textTheme.titleLarge,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '$connectedMembers / ${memberSpeakers.length} connected',
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            PopupMenuButton<String>(
                              color: AppColors.surfaceElevated,
                              onSelected: (value) {
                                if (value == 'rename') {
                                  _showRenameGroupDialog(context, ref, group);
                                } else if (value == 'delete') {
                                  ref
                                      .read(speakerGroupsProvider.notifier)
                                      .deleteGroup(group.id);
                                }
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(
                                  value: 'rename',
                                  child: Text('Rename Group'),
                                ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Text(
                                    'Delete Group',
                                    style: TextStyle(color: AppColors.error),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            if (syncTrulyActive)
                              const StatusBadge.connected(
                                label: 'Synchronized Audio Active',
                              )
                            else if (group.isPartyMode)
                              const StatusBadge(
                                label: 'Party Layout (Independent)',
                                color: AppColors.secondaryPurple,
                                icon: Icons.celebration_rounded,
                              )
                            else
                              const StatusBadge.disconnected(
                                label: 'Independent Control',
                                icon: Icons.tune_rounded,
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Party Mode'),
                          subtitle: Text(
                            audioState.multiStreamAudioSupported
                                ? 'Broadcast audio to compatible speakers when connected'
                                : 'Hardware sync unavailable — manages group speakers independently',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          value: group.isPartyMode,
                          onChanged: (enabled) => ref
                              .read(speakerGroupsProvider.notifier)
                              .togglePartyMode(group.id, enabled),
                        ),
                        const Divider(),
                        ...memberSpeakers.map((speaker) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      speaker.isConnected
                                          ? Icons.bluetooth_connected_rounded
                                          : Icons.speaker_rounded,
                                      size: 18,
                                      color: speaker.isConnected
                                          ? AppColors.success
                                          : AppColors.textMuted,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        speaker.displayName,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyLarge,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: speaker.isConnected
                                          ? 'Disconnect'
                                          : 'Connect',
                                      onPressed: () {
                                        if (speaker.isConnected) {
                                          ref
                                              .read(speakersProvider.notifier)
                                              .disconnectSpeaker(speaker.id);
                                        } else {
                                          ref
                                              .read(speakersProvider.notifier)
                                              .connectSpeaker(speaker.id);
                                        }
                                      },
                                      icon: Icon(
                                        speaker.isConnected
                                            ? Icons.link_off_rounded
                                            : Icons.link_rounded,
                                        color: AppColors.primaryCyan,
                                        size: 20,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Remove from group',
                                      onPressed: () => ref
                                          .read(speakerGroupsProvider.notifier)
                                          .removeSpeakerFromGroup(
                                            group.id,
                                            speaker.id,
                                          ),
                                      icon: const Icon(
                                        Icons.remove_circle_outline_rounded,
                                        color: AppColors.textMuted,
                                        size: 20,
                                      ),
                                    ),
                                  ],
                                ),
                                if (speaker.supportsGattVolume &&
                                    speaker.isConnected)
                                  Slider(
                                    value: (speaker.volumeLevel ?? 0.5)
                                        .clamp(0.0, 1.0),
                                    onChanged: (v) => ref
                                        .read(speakersProvider.notifier)
                                        .setSpeakerVolume(speaker.id, v),
                                  ),
                              ],
                            ),
                          );
                        }),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () => ref
                                .read(speakerGroupsProvider.notifier)
                                .connectGroupSpeakers(group.id),
                            icon: const Icon(
                              Icons.bolt_rounded,
                              color: AppColors.primaryCyan,
                            ),
                            label: const Text('Connect Group Speakers'),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}

class _CreateGroupSheet extends ConsumerStatefulWidget {
  const _CreateGroupSheet({required this.savedSpeakers});

  final List<SpeakerModel> savedSpeakers;

  @override
  ConsumerState<_CreateGroupSheet> createState() => _CreateGroupSheetState();
}

class _CreateGroupSheetState extends ConsumerState<_CreateGroupSheet> {
  final TextEditingController _nameController = TextEditingController();
  final Set<String> _selectedIds = {};
  bool _isParty = false;
  bool _submitting = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Create Speaker Group',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: 'Group Name',
              hintText: 'e.g. Living Room Stereo / Patio Party',
            ),
          ),
          const SizedBox(height: 14),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Enable Party Mode Profile'),
            subtitle: const Text(
              'Groups connected speakers for quick actions; synchronized audio depends on hardware support.',
            ),
            value: _isParty,
            onChanged: (v) => setState(() => _isParty = v),
          ),
          const SizedBox(height: 10),
          Text(
            'Select Speakers (${_selectedIds.length})',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          if (widget.savedSpeakers.isEmpty)
            Text(
              'No saved speakers yet. Discover and save speakers first.',
              style: Theme.of(context).textTheme.bodySmall,
            )
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 220),
              child: ListView(
                shrinkWrap: true,
                children: widget.savedSpeakers.map((speaker) {
                  final checked = _selectedIds.contains(speaker.id);
                  return CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    activeColor: AppColors.primaryCyan,
                    value: checked,
                    title: Text(speaker.displayName),
                    subtitle: Text(speaker.speakerType.displayName),
                    onChanged: (val) {
                      setState(() {
                        if (val == true) {
                          _selectedIds.add(speaker.id);
                        } else {
                          _selectedIds.remove(speaker.id);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
            ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: (_selectedIds.isEmpty || _submitting)
                  ? null
                  : () async {
                      setState(() => _submitting = true);
                      await ref
                          .read(speakerGroupsProvider.notifier)
                          .createGroup(
                            name: _nameController.text,
                            speakerIds: _selectedIds.toList(),
                            isPartyMode: _isParty,
                          );
                      if (context.mounted) Navigator.of(context).pop();
                    },
              child: const Text('Create Group'),
            ),
          ),
        ],
      ),
    );
  }
}
