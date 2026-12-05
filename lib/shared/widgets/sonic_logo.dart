import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';

/// Custom geometric SonicSync mark pairing a speaker cone ring and sound-wave arc.
class SonicLogo extends StatelessWidget {
  const SonicLogo({
    super.key,
    this.size = 76,
    this.showWordmark = false,
  });

  final double size;
  final bool showWordmark;

  @override
  Widget build(BuildContext context) {
    final badge = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.28),
        gradient: AppColors.cyanPurpleGradient,
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryCyan.withValues(alpha: 0.35),
            blurRadius: size * 0.36,
            spreadRadius: -size * 0.08,
          ),
        ],
      ),
      child: Container(
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(size * 0.26),
        ),
        child: Center(
          child: Icon(
            Icons.surround_sound_rounded,
            size: size * 0.52,
            color: AppColors.primaryCyan,
          ),
        ),
      ),
    );

    if (!showWordmark) return badge;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        badge,
        const SizedBox(height: 16),
        RichText(
          text: TextSpan(
            style: Theme.of(context).textTheme.displaySmall?.copyWith(
                  letterSpacing: -0.6,
                ),
            children: const [
              TextSpan(
                text: 'Sonic',
                style: TextStyle(color: AppColors.textPrimary),
              ),
              TextSpan(
                text: 'Sync',
                style: TextStyle(color: AppColors.primaryCyan),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
