import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../shared/widgets/glass_card.dart';
import '../../../shared/widgets/rename_value_dialog.dart';
import '../../../shared/widgets/speaker_illustration.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/speaker_model.dart';
import '../providers/speaker_provider.dart';

/// Displays all saved Bluetooth speakers with live status, battery where supported,
/// rename, connect/disconnect, remove, and device details navigation.
class MySpeakersScreen extends ConsumerWidget {
  const MySpeakersScreen({super.key});

  Future<void> _showRenameDialog(
    BuildContext context,
    WidgetRef ref,
    SpeakerModel speaker,
  ) async {
    final result = await RenameValueDialog.show(
      context,
      title: 'Rename Speaker',
      labelText: 'Speaker Name',
      hintText: 'e.g. Living Room Boom',
      initialValue: speaker.displayName,
    );

    if (result != null) {
      await ref
          .read(speakersProvider.notifier)
          .renameSpeaker(speaker.id, result);
    }
  }

  Future<void> _confirmRemove(
    BuildContext context,
    WidgetRef ref,
    SpeakerModel speaker,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardBackground,
        title: const Text('Remove Speaker'),
        content: Text(
          'Remove "${speaker.displayName}" from your saved SonicSync devices?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.textPrimary,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(speakersProvider.notifier).removeSpeaker(speaker.id);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final speakers = ref.watch(speakersProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('My Speakers'),
        actions: [
          IconButton(
            tooltip: 'Find Speakers',
            onPressed: () => context.go('/discover'),
            icon: const Icon(Icons.add_rounded, color: AppColors.primaryCyan),
          ),
        ],
      ),
      body: SafeArea(
        child: speakers.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SpeakerIllustration(
                        formFactor: SpeakerFormFactor.portable,
                        size: 96,
                        isConnected: false,
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'No Saved Speakers',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Scan nearby BLE speakers or import paired Classic Bluetooth audio devices to manage them here.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton.icon(
                        onPressed: () => context.go('/discover'),
                        icon: const Icon(Icons.radar_rounded),
                        label: const Text('Discover Speakers'),
                      ),
                    ],
                  ),
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
                itemCount: speakers.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final speaker = speakers[index];
                  return GlassCard(
                    highlighted: speaker.isConnected,
                    onTap: () => context.push('/speakers/${speaker.id}'),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            SpeakerIllustration(
                              formFactor: speaker.speakerType.formFactor,
                              size: 56,
                              isConnected: speaker.isConnected,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    speaker.displayName,
                                    style:
                                        Theme.of(context).textTheme.titleMedium,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${speaker.speakerType.displayName} • ${speaker.transport == SpeakerTransport.classicA2dp ? 'Classic A2DP' : 'BLE GATT'}',
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Last connected: ${DateTimeUtils.formatRelative(speaker.lastConnectedAt)}',
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            PopupMenuButton<String>(
                              color: AppColors.surfaceElevated,
                              icon: const Icon(
                                Icons.more_vert_rounded,
                                color: AppColors.textSecondary,
                              ),
                              onSelected: (action) {
                                switch (action) {
                                  case 'rename':
                                    _showRenameDialog(context, ref, speaker);
                                  case 'details':
                                    context.push('/speakers/${speaker.id}');
                                  case 'remove':
                                    _confirmRemove(context, ref, speaker);
                                }
                              },
                              itemBuilder: (ctx) => const [
                                PopupMenuItem(
                                  value: 'rename',
                                  child: Text('Rename'),
                                ),
                                PopupMenuItem(
                                  value: 'details',
                                  child: Text('Device Details'),
                                ),
                                PopupMenuItem(
                                  value: 'remove',
                                  child: Text(
                                    'Remove',
                                    style: TextStyle(color: AppColors.error),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            if (speaker.isConnected)
                              const StatusBadge.connected()
                            else if (speaker.isConnecting)
                              const StatusBadge(
                                label: 'Connecting...',
                                color: AppColors.primaryCyan,
                              )
                            else if (speaker.connectionStatus ==
                                SpeakerConnectionStatus.error)
                              const StatusBadge(
                                label: 'Connection Error',
                                color: AppColors.error,
                                icon: Icons.error_outline_rounded,
                              )
                            else
                              const StatusBadge.disconnected(),
                            const SizedBox(width: 8),
                            if (speaker.batteryLevel != null)
                              StatusBadge(
                                label: '${speaker.batteryLevel}%',
                                color: speaker.batteryLevel! > 20
                                    ? AppColors.primaryCyan
                                    : AppColors.warning,
                                icon: Icons.battery_std_rounded,
                              ),
                            const Spacer(),
                            if (speaker.isConnected)
                              OutlinedButton(
                                onPressed: () => ref
                                    .read(speakersProvider.notifier)
                                    .disconnectSpeaker(speaker.id),
                                child: const Text('Disconnect'),
                              )
                            else
                              ElevatedButton(
                                onPressed: speaker.isConnecting
                                    ? null
                                    : () async {
                                        try {
                                          await ref
                                              .read(speakersProvider.notifier)
                                              .connectSpeaker(speaker.id);
                                        } catch (e) {
                                          if (context.mounted) {
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  'Failed to connect: $e',
                                                ),
                                              ),
                                            );
                                          }
                                        }
                                      },
                                child: Text(
                                  speaker.transport ==
                                          SpeakerTransport.classicA2dp
                                      ? 'OS Route'
                                      : 'Connect',
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
      ),
    );
  }
}
