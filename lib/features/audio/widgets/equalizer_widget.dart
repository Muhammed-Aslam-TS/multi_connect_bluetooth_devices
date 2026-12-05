import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../models/audio_control_state.dart';

/// Vertical multi-band hardware equalizer widget.
/// Displays real OS EQ bands when supported, or an honest capability notice otherwise.
class EqualizerWidget extends StatelessWidget {
  const EqualizerWidget({
    super.key,
    required this.bands,
    required this.minLevel,
    required this.maxLevel,
    required this.enabled,
    required this.supported,
    required this.onBandChanged,
  });

  final List<EqualizerBand> bands;
  final int minLevel;
  final int maxLevel;
  final bool enabled;
  final bool supported;
  final void Function(int index, int levelMillibels) onBandChanged;

  @override
  Widget build(BuildContext context) {
    if (!supported || bands.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.tune_rounded,
              color: AppColors.textMuted,
              size: 24,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Hardware global equalizer is not exposed by this operating system or audio engine. Connect a speaker with a documented GATT EQ protocol or use your device system EQ.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ),
      );
    }

    return SizedBox(
      height: 210,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: List.generate(bands.length, (i) {
          final band = bands[i];
          final db = (band.levelMillibels / 100.0).toStringAsFixed(0);
          return Expanded(
            child: Column(
              children: [
                Text(
                  '${band.levelMillibels > 0 ? '+' : ''}$db dB',
                  style: TextStyle(
                    fontSize: 10.5,
                    color: enabled ? AppColors.primaryCyan : AppColors.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Expanded(
                  child: RotatedBox(
                    quarterTurns: 3,
                    child: Slider(
                      min: minLevel.toDouble(),
                      max: maxLevel.toDouble(),
                      value: band.levelMillibels
                          .toDouble()
                          .clamp(minLevel.toDouble(), maxLevel.toDouble()),
                      onChanged: enabled
                          ? (val) => onBandChanged(i, val.round())
                          : null,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  band.frequencyLabel,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 11,
                      ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}
