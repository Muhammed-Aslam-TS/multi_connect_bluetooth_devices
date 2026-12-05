import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../shared/widgets/glass_card.dart';
import '../../../shared/widgets/sonic_logo.dart';
import '../../../shared/widgets/sound_wave_visualizer.dart';
import '../../../shared/widgets/speaker_illustration.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../audio/providers/audio_control_provider.dart';
import '../../bluetooth/providers/bluetooth_providers.dart';
import '../../groups/providers/speaker_group_provider.dart';
import '../../speakers/models/speaker_model.dart';
import '../../speakers/providers/speaker_provider.dart';
import '../widgets/quick_stats_row.dart';

/// Home Dashboard displaying live speaker stats, group status, quick actions,
/// and recently connected devices.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final speakers = ref.watch(speakersProvider);
    final connectedSpeakers = ref.watch(connectedSpeakersProvider);
    final groups = ref.watch(speakerGroupsProvider);
    final btStatus = ref.watch(bluetoothControllerProvider);
    final audioState = ref.watch(audioControlProvider);

    final partyGroups = groups.where((g) => g.isPartyMode).toList();
    final recentSpeakers = speakers.take(4).toList();
    final quickConnectTarget = speakers.cast<SpeakerModel?>().firstWhere(
          (s) => s != null && !s.isConnected,
          orElse: () => null,
        );

    final activeBtOutputs =
        audioState.activeOutputs.where((o) => o.isBluetooth).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primaryCyan,
          backgroundColor: AppColors.cardBackground,
          onRefresh: () async {
            await Future.wait([
              ref.read(speakersProvider.notifier).syncClassicDevices(),
              ref.read(audioControlProvider.notifier).refresh(),
              ref.read(classicAudioDevicesProvider.notifier).refresh(),
            ]);
          },
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
                sliver: SliverList.list(
                  children: [
                    // Branding header
                    Row(
                      children: [
                        const SonicLogo(size: 42),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'SonicSync',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              Text(
                                btStatus.isBluetoothOn
                                    ? 'Bluetooth Ready'
                                    : 'Bluetooth Off / Unavailable',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: btStatus.isBluetoothOn
                                          ? AppColors.primaryCyan
                                          : AppColors.warning,
                                    ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Settings',
                          onPressed: () => context.push('/settings'),
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.cardBackground,
                            side: const BorderSide(color: AppColors.border),
                          ),
                          icon: const Icon(
                            Icons.settings_outlined,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Hero status card
                    GlassCard(
                      highlighted: connectedSpeakers.isNotEmpty ||
                          activeBtOutputs.isNotEmpty,
                      gradient: AppColors.cardGlowGradient,
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              if (connectedSpeakers.isNotEmpty)
                                StatusBadge.connected(
                                  label:
                                      '${connectedSpeakers.length} Active Speaker${connectedSpeakers.length == 1 ? '' : 's'}',
                                )
                              else if (activeBtOutputs.isNotEmpty)
                                StatusBadge.connected(
                                  label: activeBtOutputs.first.name,
                                )
                              else
                                const StatusBadge.disconnected(
                                  label: 'No Active Speakers',
                                ),
                              if (partyGroups.isNotEmpty)
                                StatusBadge(
                                  label: '${partyGroups.length} Group Ready',
                                  color: AppColors.secondaryPurple,
                                  icon: Icons.celebration_rounded,
                                ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          Row(
                            children: [
                              SpeakerIllustration(
                                formFactor: connectedSpeakers.isNotEmpty
                                    ? connectedSpeakers
                                        .first.speakerType.formFactor
                                    : SpeakerFormFactor.portable,
                                size: 74,
                                isConnected: connectedSpeakers.isNotEmpty ||
                                    activeBtOutputs.isNotEmpty,
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      connectedSpeakers.isNotEmpty
                                          ? connectedSpeakers.first.displayName
                                          : (activeBtOutputs.isNotEmpty
                                              ? activeBtOutputs.first.name
                                              : 'Ready to Connect'),
                                      style: Theme.of(context)
                                          .textTheme
                                          .headlineSmall,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      audioState.multiStreamAudioSupported
                                          ? 'Multi-stream: ${audioState.multiStreamTechnology}'
                                          : activeBtOutputs.isNotEmpty
                                              ? 'Active OS route: ${activeBtOutputs.first.transport}'
                                              : 'Scan nearby BLE speakers or inspect paired Classic audio devices.',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: AppColors.textSecondary,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Center(
                            child: SoundWaveVisualizer(
                              barCount: 19,
                              height: 30,
                              barWidth: 3.5,
                              spacing: 4.5,
                              active: connectedSpeakers.isNotEmpty ||
                                  activeBtOutputs.isNotEmpty,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Summary metrics
                    QuickStatsRow(
                      savedCount: speakers.length,
                      connectedCount: connectedSpeakers.length,
                      groupCount: groups.length,
                      onTapSaved: () => context.go('/speakers'),
                      onTapGroups: () => context.go('/groups'),
                    ),
                    const SizedBox(height: 18),

                    // Primary quick action buttons
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () async {
                              if (quickConnectTarget != null) {
                                try {
                                  await ref
                                      .read(speakersProvider.notifier)
                                      .connectSpeaker(quickConnectTarget.id);
                                } catch (e) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Could not connect to ${quickConnectTarget.displayName}: $e',
                                        ),
                                      ),
                                    );
                                  }
                                }
                              } else {
                                context.go('/discover');
                              }
                            },
                            icon: const Icon(Icons.bolt_rounded),
                            label: Text(
                              quickConnectTarget != null
                                  ? 'Quick Connect'
                                  : 'Connect Device',
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => context.go('/discover'),
                            icon: const Icon(
                              Icons.radar_rounded,
                              color: AppColors.primaryCyan,
                            ),
                            label: const Text('Find Speakers'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Speaker Group status summary
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Speaker Groups',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        TextButton(
                          onPressed: () => context.go('/groups'),
                          child: const Text(
                            'Manage',
                            style: TextStyle(color: AppColors.primaryCyan),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (groups.isEmpty)
                      GlassCard(
                        onTap: () => context.go('/groups'),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.secondaryPurple
                                    .withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.speaker_group_rounded,
                                color: AppColors.secondaryPurple,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'No Speaker Groups Yet',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(fontSize: 15),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Group saved speakers for organized multi-device control.',
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: AppColors.textMuted,
                            ),
                          ],
                        ),
                      )
                    else
                      GlassCard(
                        onTap: () => context.go('/groups'),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.secondaryPurple
                                    .withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.speaker_group_rounded,
                                color: AppColors.secondaryPurple,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    groups.first.name,
                                    style:
                                        Theme.of(context).textTheme.titleMedium,
                                  ),
                                  Text(
                                    '${groups.first.speakerIds.length} speaker(s) • '
                                    '${audioState.multiStreamAudioSupported && groups.first.isPartyMode ? 'Multi-stream hardware active' : 'Independent control'}',
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: AppColors.textMuted,
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 24),

                    // Recently connected devices
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Recently Connected',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        if (speakers.isNotEmpty)
                          TextButton(
                            onPressed: () => context.go('/speakers'),
                            child: const Text(
                              'See All',
                              style: TextStyle(color: AppColors.primaryCyan),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (recentSpeakers.isEmpty)
                      GlassCard(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.bluetooth_searching_rounded,
                              size: 36,
                              color: AppColors.textMuted,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'No Saved Speakers Yet',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Tap "Find Speakers" to scan nearby BLE peripherals or import paired Classic Bluetooth audio devices.',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      )
                    else
                      ...recentSpeakers.map(
                        (speaker) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: GlassCard(
                            onTap: () =>
                                context.push('/speakers/${speaker.id}'),
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                SpeakerIllustration(
                                  formFactor: speaker.speakerType.formFactor,
                                  size: 48,
                                  isConnected: speaker.isConnected,
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        speaker.displayName,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium
                                            ?.copyWith(fontSize: 15),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        '${DateTimeUtils.formatRelative(speaker.lastConnectedAt)}'
                                        '${speaker.batteryLevel != null ? ' • ${speaker.batteryLevel}% battery' : ''}',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                if (speaker.isConnected)
                                  const StatusBadge.connected()
                                else
                                  TextButton(
                                    onPressed: speaker.isConnecting
                                        ? null
                                        : () async {
                                            try {
                                              await ref
                                                  .read(speakersProvider
                                                      .notifier)
                                                  .connectSpeaker(speaker.id);
                                            } catch (e) {
                                              if (context.mounted) {
                                                ScaffoldMessenger.of(context)
                                                    .showSnackBar(
                                                  SnackBar(
                                                    content: Text(
                                                      'Connection failed: $e',
                                                    ),
                                                  ),
                                                );
                                              }
                                            }
                                          },
                                    child: Text(
                                      speaker.isConnecting
                                          ? 'Connecting...'
                                          : 'Connect',
                                      style: const TextStyle(
                                        color: AppColors.primaryCyan,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
