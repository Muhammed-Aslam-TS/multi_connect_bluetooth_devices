import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';

/// Compact semantic pill badge for connection, transport, and capability states.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    required this.color,
    this.icon,
    this.pulsing = false,
  });

  const StatusBadge.connected({
    super.key,
    this.label = 'Connected',
    this.icon = Icons.bluetooth_connected_rounded,
  })  : color = AppColors.success,
        pulsing = true;

  const StatusBadge.disconnected({
    super.key,
    this.label = 'Offline',
    this.icon = Icons.bluetooth_disabled_rounded,
  })  : color = AppColors.textMuted,
        pulsing = false;

  const StatusBadge.warning({
    super.key,
    required this.label,
    this.icon = Icons.info_outline_rounded,
  })  : color = AppColors.warning,
        pulsing = false;

  final String label;
  final Color color;
  final IconData? icon;
  final bool pulsing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (pulsing)
            Container(
              width: 7,
              height: 7,
              margin: const EdgeInsets.only(right: 6),
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: 0.7),
                    blurRadius: 6,
                  ),
                ],
              ),
            )
          else if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }
}
