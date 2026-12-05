import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';

/// Premium rounded card surface with optional subtle glassmorphism and highlight border.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = 20,
    this.highlighted = false,
    this.useBlur = false,
    this.onTap,
    this.gradient,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final bool highlighted;
  final bool useBlur;
  final VoidCallback? onTap;
  final Gradient? gradient;

  @override
  Widget build(BuildContext context) {
    final borderColor = highlighted
        ? AppColors.primaryCyan.withValues(alpha: 0.45)
        : AppColors.border;

    final radius = BorderRadius.circular(borderRadius);

    Widget innerContent = Padding(
      padding: padding,
      child: child,
    );

    if (onTap != null) {
      innerContent = InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: innerContent,
      );
    }

    Widget content = Container(
      decoration: BoxDecoration(
        color: gradient == null
            ? (useBlur ? AppColors.glassSurface : AppColors.cardBackground)
            : null,
        gradient: gradient,
        borderRadius: radius,
        border: Border.all(color: borderColor, width: highlighted ? 1.2 : 1),
        boxShadow: highlighted
            ? [
                BoxShadow(
                  color: AppColors.primaryCyan.withValues(alpha: 0.12),
                  blurRadius: 20,
                  spreadRadius: -4,
                ),
              ]
            : null,
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: innerContent,
      ),
    );

    if (useBlur) {
      content = ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: content,
        ),
      );
    }

    return content;
  }
}
