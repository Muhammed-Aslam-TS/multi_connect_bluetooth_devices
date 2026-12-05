import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../shared/widgets/glass_card.dart';
import '../../../shared/widgets/speaker_illustration.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/speaker_model.dart';
import '../models/speaker_protocol.dart';
import '../providers/speaker_provider.dart';

/// Detailed hardware, GATT service, protocol driver, and capability view for a speaker.
class SpeakerDetailScreen extends ConsumerWidget {
  const SpeakerDetailScreen({super.key, required this.speakerId});

  final String speakerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final speaker = ref.watch(speakerByIdProvider(speakerId));

    if (speaker == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: const Text('Speaker Details')),
        body: const Center(
          child: Text('Speaker not found or has been removed.'),
        ),
      );
    }

    final capabilities = SpeakerProtocolRegistry.capabilitiesOf(speaker);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(speaker.displayName),
        actions: [
          IconButton(
            tooltip: 'Remove Speaker',
            onPressed: () async {
              await ref
                  .read(speakersProvider.notifier)
                  .removeSpeaker(speaker.id);
              if (context.mounted) context.pop();
            },
            icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            GlassCard(
              highlighted: speaker.isConnected,
              gradient: AppColors.cardGlowGradient,
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  SpeakerIllustration(
                    formFactor: speaker.speakerType.formFactor,
                    size: 96,
                    isConnected: speaker.isConnected,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    speaker.displayName,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    speaker.id,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      if (speaker.isConnected)
                        const StatusBadge.connected()
                      else
                        const StatusBadge.disconnected(),
                      if (speaker.batteryLevel != null)
                        StatusBadge(
                          label: 'Battery ${speaker.batteryLevel}%',
                          color: AppColors.primaryCyan,
                          icon: Icons.battery_charging_full_rounded,
                        ),
                      StatusBadge(
                        label: capabilities.protocolName,
                        color: AppColors.secondaryPurple,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: speaker.isConnected
                        ? OutlinedButton.icon(
                            onPressed: () => ref
                                .read(speakersProvider.notifier)
                                .disconnectSpeaker(speaker.id),
                            icon: const Icon(Icons.link_off_rounded),
                            label: const Text('Disconnect'),
                          )
                        : ElevatedButton.icon(
                            onPressed: speaker.isConnecting
                                ? null
                                : () => ref
                                    .read(speakersProvider.notifier)
                                    .connectSpeaker(speaker.id),
                            icon: const Icon(Icons.bluetooth_connected_rounded),
                            label: Text(
                              speaker.isConnecting
                                  ? 'Connecting...'
                                  : (speaker.transport ==
                                          SpeakerTransport.classicA2dp
                                      ? 'Open OS Bluetooth Settings'
                                      : 'Connect via BLE'),
                            ),
                          ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Form Factor Selector
            GlassCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Speaker Form Factor',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: SpeakerType.values.map((type) {
                      final selected = speaker.speakerType == type;
                      return ChoiceChip(
                        label: Text(type.displayName),
                        selected: selected,
                        selectedColor:
                            AppColors.primaryCyan.withValues(alpha: 0.2),
                        labelStyle: TextStyle(
                          color: selected
                              ? AppColors.primaryCyan
                              : AppColors.textSecondary,
                        ),
                        side: BorderSide(
                          color: selected
                              ? AppColors.primaryCyan
                              : AppColors.border,
                        ),
                        onSelected: (_) {
                          ref
                              .read(speakersProvider.notifier)
                              .changeSpeakerType(speaker.id, type);
                        },
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Direct LE Audio Hardware Volume (only shown if GATT 0x1844 supported)
            if (speaker.supportsGattVolume)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: GlassCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'LE Audio GATT Volume',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            '${((speaker.volumeLevel ?? 0.5) * 100).round()}%',
                            style: const TextStyle(
                              color: AppColors.primaryCyan,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      Slider(
                        value: (speaker.volumeLevel ?? 0.5).clamp(0.0, 1.0),
                        onChanged: speaker.isConnected
                            ? (v) => ref
                                .read(speakersProvider.notifier)
                                .setSpeakerVolume(speaker.id, v)
                            : null,
                      ),
                    ],
                  ),
                ),
              ),

            // Hardware & Protocol Info
            GlassCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hardware & Protocol Diagnostics',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  _InfoRow(
                    label: 'Manufacturer',
                    value: speaker.manufacturer ?? 'Not exposed',
                  ),
                  _InfoRow(
                    label: 'Model Number',
                    value: speaker.modelNumber ?? 'Not exposed',
                  ),
                  _InfoRow(
                    label: 'Firmware',
                    value: speaker.firmwareVersion ?? 'Not exposed',
                  ),
                  _InfoRow(
                    label: 'Battery Service (0x180F)',
                    value: speaker.supportsBatteryService
                        ? 'Supported'
                        : 'Unavailable',
                  ),
                  _InfoRow(
                    label: 'GATT Volume Control (0x1844)',
                    value: speaker.supportsGattVolume
                        ? 'Supported'
                        : 'Unavailable',
                  ),
                  _InfoRow(
                    label: 'Last Connected',
                    value: DateTimeUtils.formatRelative(speaker.lastConnectedAt),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    capabilities.notes,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Discovered GATT Service UUIDs
            GlassCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Discovered GATT Services (${speaker.serviceUuids.length})',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  if (speaker.serviceUuids.isEmpty)
                    Text(
                      'Connect over BLE to inspect advertised GATT services.',
                      style: Theme.of(context).textTheme.bodySmall,
                    )
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: speaker.serviceUuids
                          .map(
                            (uuid) => Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceElevated,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Text(
                                uuid.toUpperCase(),
                                style: const TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 11.5,
                                  color: AppColors.primaryCyan,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w500,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
