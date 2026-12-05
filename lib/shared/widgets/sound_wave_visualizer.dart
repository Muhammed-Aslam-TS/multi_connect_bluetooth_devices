import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';

/// Animated acoustic sound-wave bar visualizer for splash, dashboard, and audio views.
class SoundWaveVisualizer extends StatefulWidget {
  const SoundWaveVisualizer({
    super.key,
    this.barCount = 15,
    this.height = 48,
    this.barWidth = 4,
    this.spacing = 4,
    this.active = true,
    this.color = AppColors.primaryCyan,
    this.secondaryColor = AppColors.secondaryPurple,
  });

  final int barCount;
  final double height;
  final double barWidth;
  final double spacing;
  final bool active;
  final Color color;
  final Color secondaryColor;

  @override
  State<SoundWaveVisualizer> createState() => _SoundWaveVisualizerState();
}

class _SoundWaveVisualizerState extends State<SoundWaveVisualizer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    if (widget.active) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant SoundWaveVisualizer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active != oldWidget.active) {
      if (widget.active) {
        _controller.repeat();
      } else {
        _controller.stop();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final phase = _controller.value * 2 * math.pi;
          return Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: List.generate(widget.barCount, (index) {
              final centerDistance =
                  (index - (widget.barCount - 1) / 2).abs() /
                      ((widget.barCount - 1) / 2).clamp(1, 100);
              final envelope = 1.0 - (centerDistance * 0.48);
              final wave = widget.active
                  ? (0.35 +
                      0.65 *
                          ((math.sin(phase + index * 0.65) + 1) / 2) *
                          envelope)
                  : 0.22 * envelope;

              final barColor = Color.lerp(
                widget.color,
                widget.secondaryColor,
                index / math.max(1, widget.barCount - 1),
              )!;

              return Container(
                width: widget.barWidth,
                height: (widget.height * wave).clamp(6.0, widget.height),
                margin: EdgeInsets.symmetric(horizontal: widget.spacing / 2),
                decoration: BoxDecoration(
                  color: barColor.withValues(alpha: widget.active ? 0.95 : 0.45),
                  borderRadius: BorderRadius.circular(widget.barWidth),
                  boxShadow: widget.active
                      ? [
                          BoxShadow(
                            color: barColor.withValues(alpha: 0.35),
                            blurRadius: 6,
                          ),
                        ]
                      : null,
                ),
              );
            }),
          );
        },
      ),
    );
  }
}
