import 'package:material_ui/material_ui.dart';

/// Design tokens for the SonicSync dark precision-audio aesthetic.
abstract final class AppColors {
  /// Primary canvas dark navy background (#080D18).
  static const Color background = Color(0xFF080D18);

  /// Secondary elevated surface / card background (#111A2B).
  static const Color cardBackground = Color(0xFF111A2B);

  /// Slightly brighter surface for nested elements and modal sheets.
  static const Color surfaceElevated = Color(0xFF18243C);

  /// Frosted glass tint base.
  static const Color glassSurface = Color(0xCC111A2B);

  /// Primary electric cyan accent (#00D9FF).
  static const Color primaryCyan = Color(0xFF00D9FF);

  /// Secondary deep indigo/purple accent (#6366F1).
  static const Color secondaryPurple = Color(0xFF6366F1);

  /// Semantic status colors.
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);

  /// Typography colors.
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color textMuted = Color(0xFF64748B);

  /// Subtle hairline borders.
  static const Color border = Color(0xFF1E293B);
  static const Color borderHighlight = Color(0xFF283A5C);

  /// Signature gradients used sparingly on focal actions and indicators.
  static const LinearGradient cyanPurpleGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primaryCyan, secondaryPurple],
  );

  static const LinearGradient cardGlowGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF162238), Color(0xFF0E1626)],
  );

  static const RadialGradient ambientCyanGlow = RadialGradient(
    colors: [Color(0x3300D9FF), Color(0x0000D9FF)],
  );
}
