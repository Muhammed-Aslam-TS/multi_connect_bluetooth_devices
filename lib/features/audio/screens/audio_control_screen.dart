import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../shared/widgets/glass_card.dart';
import '../../../shared/widgets/sound_wave_visualizer.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/audio_control_state.dart';
import '../providers/audio_control_provider.dart';
import '../widgets/equalizer_widget.dart';

/// Advanced audio control interface providing real OS volume, mute,
/// media transport, bass/treble shaping, and multi-band hardware equalizer.
class AudioControlScreen extends ConsumerWidget {
  const AudioControlScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final audio = ref.watch(audioControlProvider);
    final notifier = ref.read(audioControlProvider.notifier);

    final activeBt = audio.activeOutputs.where((o) => o.isBluetooth).toList();
    final routeLabel = activeBt.isNotEmpty
        ? activeBt.first.name
        : (audio.activeOutputs.isNotEmpty
            ? audio.activeOutputs.first.name
            : 'Device Audio Output');

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Audio Control'),
        actions: [
          IconButton(
            tooltip: 'Refresh Audio Engine',
            onPressed: notifier.refresh,
            icon: const Icon(
              Icons.refresh_rounded,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            // Active audio route card
            GlassCard(
              highlighted: activeBt.isNotEmpty,
              gradient: AppColors.cardGlowGradient,
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (activeBt.isNotEmpty)
                        const StatusBadge.connected(label: 'Bluetooth Audio Active')
                      else
                        const StatusBadge.warning(label: 'Built-in / Local Route'),
                      Text(
                        '${(audio.volume * 100).round()}%',
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              color: AppColors.primaryCyan,
                            ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    routeLabel,
                    style: Theme.of(context).textTheme.titleLarge,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    audio.multiStreamTechnology,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 14),
                  Center(
                    child: SoundWaveVisualizer(
                      barCount: 21,
                      height: 32,
                      barWidth: 3.5,
                      spacing: 4,
                      active: !audio.isMuted && activeBt.isNotEmpty,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Master Volume & Mute
            GlassCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Master Volume',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      IconButton.filledTonal(
                        onPressed:
                            audio.volumeWritable ? notifier.toggleMute : null,
                        style: IconButton.styleFrom(
                          backgroundColor: audio.isMuted
                              ? AppColors.error.withValues(alpha: 0.2)
                              : AppColors.surfaceElevated,
                        ),
                        icon: Icon(
                          audio.isMuted
                              ? Icons.volume_off_rounded
                              : Icons.volume_up_rounded,
                          color: audio.isMuted
                              ? AppColors.error
                              : AppColors.primaryCyan,
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    value: audio.volume.clamp(0.0, 1.0),
                    onChanged: audio.volumeWritable ? notifier.setVolume : null,
                  ),
                  if (!audio.volumeWritable)
                    Text(
                      audio.platform == 'ios'
                          ? 'iOS reports live output volume (${(audio.volume * 100).round()}%) and restricts programmatic system volume writes. Use hardware buttons or connect an LE Audio GATT speaker.'
                          : 'System volume control is unavailable on this platform target.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Playback Transport Controls
            GlassCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Playback Controls',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      StatusBadge(
                        label: audio.mediaControlsSupported
                            ? 'System Media Keys'
                            : 'OS Restricted',
                        color: audio.mediaControlsSupported
                            ? AppColors.primaryCyan
                            : AppColors.textMuted,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _TransportButton(
                        icon: Icons.skip_previous_rounded,
                        enabled: audio.mediaControlsSupported,
                        onPressed: () => notifier.sendMediaCommand('previous'),
                      ),
                      _TransportButton(
                        icon: Icons.play_arrow_rounded,
                        primary: true,
                        enabled: audio.mediaControlsSupported,
                        onPressed: () => notifier.sendMediaCommand('play_pause'),
                      ),
                      _TransportButton(
                        icon: Icons.skip_next_rounded,
                        enabled: audio.mediaControlsSupported,
                        onPressed: () => notifier.sendMediaCommand('next'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Bass & Treble Adjustments
            GlassCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Tone Shaping',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      StatusBadge(
                        label: (audio.equalizerSupported ||
                                audio.bassBoostSupported)
                            ? 'Hardware DSP'
                            : 'Unavailable',
                        color: (audio.equalizerSupported ||
                                audio.bassBoostSupported)
                            ? AppColors.success
                            : AppColors.textMuted,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Bass'),
                      Text(
                        '${(audio.bassBias * 100).round()}%',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                  Slider(
                    min: -1.0,
                    max: 1.0,
                    value: audio.bassBias.clamp(-1.0, 1.0),
                    onChanged: (audio.equalizerSupported ||
                            audio.bassBoostSupported)
                        ? notifier.updateBassAdjustment
                        : null,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Treble'),
                      Text(
                        '${(audio.trebleBias * 100).round()}%',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                  Slider(
                    min: -1.0,
                    max: 1.0,
                    value: audio.trebleBias.clamp(-1.0, 1.0),
                    onChanged: audio.equalizerSupported
                        ? notifier.updateTrebleAdjustment
                        : null,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Equalizer & Presets
            GlassCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Equalizer',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Switch(
                        value: audio.equalizerEnabled,
                        onChanged: audio.equalizerSupported
                            ? notifier.setEqualizerEnabled
                            : null,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: EqPreset.values.map((preset) {
                        final selected = audio.selectedPreset == preset;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(preset.label),
                            selected: selected,
                            selectedColor:
                                AppColors.primaryCyan.withValues(alpha: 0.2),
                            labelStyle: TextStyle(
                              color: selected
                                  ? AppColors.primaryCyan
                                  : AppColors.textSecondary,
                              fontWeight: selected
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                            ),
                            side: BorderSide(
                              color: selected
                                  ? AppColors.primaryCyan
                                  : AppColors.border,
                            ),
                            onSelected: audio.equalizerSupported
                                ? (_) => notifier.applyPreset(preset)
                                : null,
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  EqualizerWidget(
                    bands: audio.bands,
                    minLevel: audio.minBandLevel,
                    maxLevel: audio.maxBandLevel,
                    enabled: audio.equalizerEnabled,
                    supported: audio.equalizerSupported,
                    onBandChanged: notifier.updateBand,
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

class _TransportButton extends StatelessWidget {
  const _TransportButton({
    required this.icon,
    required this.enabled,
    required this.onPressed,
    this.primary = false,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onPressed;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final size = primary ? 62.0 : 48.0;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: primary && enabled ? AppColors.cyanPurpleGradient : null,
        color: primary
            ? (enabled ? null : AppColors.surfaceElevated)
            : AppColors.surfaceElevated,
        border: Border.all(
          color: enabled ? AppColors.borderHighlight : AppColors.border,
        ),
      ),
      child: IconButton(
        onPressed: enabled ? onPressed : null,
        icon: Icon(
          icon,
          size: primary ? 30 : 24,
          color: primary
              ? (enabled ? AppColors.background : AppColors.textMuted)
              : (enabled ? AppColors.textPrimary : AppColors.textMuted),
        ),
      ),
    );
  }
}
