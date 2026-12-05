import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../shared/widgets/glass_card.dart';

/// Responsive 3-column summary metrics row for the Home Dashboard.
class QuickStatsRow extends StatelessWidget {
  const QuickStatsRow({
    super.key,
    required this.savedCount,
    required this.connectedCount,
    required this.groupCount,
    this.onTapSaved,
    this.onTapGroups,
  });

  final int savedCount;
  final int connectedCount;
  final int groupCount;
  final VoidCallback? onTapSaved;
  final VoidCallback? onTapGroups;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _StatTile(
            label: 'Saved',
            value: '$savedCount',
            icon: Icons.speaker_rounded,
            accent: AppColors.primaryCyan,
            onTap: onTapSaved,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatTile(
            label: 'Connected',
            value: '$connectedCount',
            icon: Icons.bluetooth_connected_rounded,
            accent: connectedCount > 0 ? AppColors.success : AppColors.textMuted,
            onTap: onTapSaved,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatTile(
            label: 'Groups',
            value: '$groupCount',
            icon: Icons.speaker_group_rounded,
            accent: AppColors.secondaryPurple,
            onTap: onTapGroups,
          ),
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color accent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      borderRadius: 18,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: accent),
          const SizedBox(height: 10),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontSize: 22,
                ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
          ),
        ],
      ),
    );
  }
}
