import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:readme/app/theme/motion_tokens.dart';

/// Circular progress ring card built with [CustomPaint] for daily and yearly
/// reading goals.
class GoalRingCard extends StatelessWidget {
  const GoalRingCard({
    super.key,
    required this.title,
    required this.valueLabel,
    required this.targetLabel,
    required this.progress,
    required this.color,
    this.semanticsLabel,
  });

  final String title;
  final String valueLabel;
  final String targetLabel;
  final double progress;
  final Color color;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final clamped = progress.clamp(0.0, 1.0);
    final pct = (clamped * 100).round();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final goalMet = clamped >= 1.0;

    return Semantics(
      label: semanticsLabel ?? '$title: $valueLabel, $targetLabel, $pct percent',
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 96,
                height: 96,
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(
                    begin: reduceMotion ? clamped : 0.0,
                    end: clamped,
                  ),
                  duration: reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 360),
                  curve: kEaseOut,
                  builder: (context, animatedValue, child) {
                    return CustomPaint(
                      painter: _RingPainter(
                        progress: animatedValue,
                        trackColor: colors.surfaceContainerHighest,
                        progressColor: goalMet ? const Color(0xFF2E7D32) : color,
                        strokeWidth: 9,
                      ),
                      child: child,
                    );
                  },
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: MediaQuery.withClampedTextScaling(
                        maxScaleFactor: 1.35,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                valueLabel,
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              Text(
                                '$pct%',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: goalMet
                                      ? const Color(0xFF2E7D32)
                                      : colors.onSurfaceVariant,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleSmall,
              ),
              const SizedBox(height: 2),
              Text(
                targetLabel,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
    required this.strokeWidth,
  });

  final double progress;
  final Color trackColor;
  final Color progressColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    if (radius <= 0) return;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);

    final clamped = progress.clamp(0.0, 1.0);
    if (clamped <= 0) return;

    final arcPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    const startAngle = -math.pi / 2;
    final sweepAngle = math.max(0.06, 2 * math.pi * clamped);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.progressColor != progressColor ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
