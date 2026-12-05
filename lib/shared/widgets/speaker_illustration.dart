import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';

/// Visual category for custom hardware speaker illustrations.
enum SpeakerFormFactor {
  portable,
  studio,
  soundbar,
  partyTower,
}

/// Custom vector-rendered speaker hardware illustration matching SonicSync's dark UI.
class SpeakerIllustration extends StatelessWidget {
  const SpeakerIllustration({
    super.key,
    this.formFactor = SpeakerFormFactor.portable,
    this.size = 64,
    this.isConnected = false,
    this.accentColor = AppColors.primaryCyan,
  });

  final SpeakerFormFactor formFactor;
  final double size;
  final bool isConnected;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _SpeakerPainter(
          formFactor: formFactor,
          isConnected: isConnected,
          accentColor: accentColor,
        ),
      ),
    );
  }
}

class _SpeakerPainter extends CustomPainter {
  _SpeakerPainter({
    required this.formFactor,
    required this.isConnected,
    required this.accentColor,
  });

  final SpeakerFormFactor formFactor;
  final bool isConnected;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w / 2, h / 2);

    if (isConnected) {
      final glowPaint = Paint()
        ..color = accentColor.withValues(alpha: 0.16)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
      canvas.drawCircle(center, w * 0.44, glowPaint);
    }

    final chassisPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF233252), Color(0xFF0E1626)],
      ).createShader(Rect.fromLTWH(0, 0, w, h));

    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = isConnected
          ? accentColor.withValues(alpha: 0.8)
          : AppColors.borderHighlight;

    final conePaint = Paint()
      ..color = const Color(0xFF090F1A);

    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = isConnected ? 2.0 : 1.2
      ..color = isConnected
          ? accentColor
          : AppColors.textMuted.withValues(alpha: 0.45);

    switch (formFactor) {
      case SpeakerFormFactor.portable:
        final rect = RRect.fromRectAndRadius(
          Rect.fromCenter(center: center, width: w * 0.62, height: h * 0.82),
          Radius.circular(w * 0.22),
        );
        canvas.drawRRect(rect, chassisPaint);
        canvas.drawRRect(rect, borderPaint);
        // Upper tweeter & lower woofer
        canvas.drawCircle(Offset(w * 0.5, h * 0.34), w * 0.11, conePaint);
        canvas.drawCircle(Offset(w * 0.5, h * 0.34), w * 0.11, ringPaint);
        canvas.drawCircle(Offset(w * 0.5, h * 0.64), w * 0.17, conePaint);
        canvas.drawCircle(Offset(w * 0.5, h * 0.64), w * 0.17, ringPaint);
        break;

      case SpeakerFormFactor.studio:
        final rect = RRect.fromRectAndRadius(
          Rect.fromCenter(center: center, width: w * 0.72, height: h * 0.84),
          Radius.circular(w * 0.12),
        );
        canvas.drawRRect(rect, chassisPaint);
        canvas.drawRRect(rect, borderPaint);
        canvas.drawCircle(Offset(w * 0.5, h * 0.30), w * 0.09, conePaint);
        canvas.drawCircle(Offset(w * 0.5, h * 0.30), w * 0.09, ringPaint);
        canvas.drawCircle(Offset(w * 0.5, h * 0.62), w * 0.21, conePaint);
        canvas.drawCircle(Offset(w * 0.5, h * 0.62), w * 0.21, ringPaint);
        canvas.drawCircle(
          Offset(w * 0.5, h * 0.62),
          w * 0.07,
          Paint()..color = isConnected ? accentColor : AppColors.textMuted,
        );
        break;

      case SpeakerFormFactor.soundbar:
        final rect = RRect.fromRectAndRadius(
          Rect.fromCenter(center: center, width: w * 0.90, height: h * 0.36),
          Radius.circular(h * 0.14),
        );
        canvas.drawRRect(rect, chassisPaint);
        canvas.drawRRect(rect, borderPaint);
        for (final xFactor in [0.24, 0.50, 0.76]) {
          canvas.drawCircle(Offset(w * xFactor, h * 0.50), h * 0.09, conePaint);
          canvas.drawCircle(Offset(w * xFactor, h * 0.50), h * 0.09, ringPaint);
        }
        break;

      case SpeakerFormFactor.partyTower:
        final rect = RRect.fromRectAndRadius(
          Rect.fromCenter(center: center, width: w * 0.56, height: h * 0.88),
          Radius.circular(w * 0.12),
        );
        canvas.drawRRect(rect, chassisPaint);
        canvas.drawRRect(rect, borderPaint);
        canvas.drawCircle(Offset(w * 0.5, h * 0.33), w * 0.16, conePaint);
        canvas.drawCircle(Offset(w * 0.5, h * 0.33), w * 0.16, ringPaint);
        canvas.drawCircle(Offset(w * 0.5, h * 0.67), w * 0.16, conePaint);
        canvas.drawCircle(
          Offset(w * 0.5, h * 0.67),
          w * 0.16,
          ringPaint..color = isConnected ? AppColors.secondaryPurple : ringPaint.color,
        );
        break;
    }

    // Status LED dot
    if (isConnected) {
      canvas.drawCircle(
        Offset(w * 0.5, h * 0.16),
        2.5,
        Paint()..color = AppColors.success,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SpeakerPainter oldDelegate) {
    return oldDelegate.formFactor != formFactor ||
        oldDelegate.isConnected != isConnected ||
        oldDelegate.accentColor != accentColor;
  }
}
