import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' hide TextDirection;

import 'package:readme/features/insights/utils/reading_analytics.dart';

/// 12-week × 7-day GitHub-style reading activity heatmap with tap inspection.
class ReadingHeatmap extends StatefulWidget {
  const ReadingHeatmap({
    super.key,
    required this.dailyMinutes,
    required this.dailyGoalMinutes,
    required this.referenceDate,
  });

  final Map<DateTime, int> dailyMinutes;
  final int dailyGoalMinutes;
  final DateTime referenceDate;

  @override
  State<ReadingHeatmap> createState() => _ReadingHeatmapState();
}

class _ReadingHeatmapState extends State<ReadingHeatmap> {
  static const int _weeks = 12;
  static const List<String> _weekdayLabels = [
    'M',
    '',
    'W',
    '',
    'F',
    '',
    '',
  ];

  DateTime? _selectedDay;

  int _levelForMinutes(int minutes) {
    if (minutes <= 0) return 0;
    final goal = math.max(10, widget.dailyGoalMinutes);
    final ratio = minutes / goal;
    if (ratio < 0.25) return 1;
    if (ratio < 0.6) return 2;
    if (ratio < 1.0) return 3;
    return 4;
  }

  Color _colorForLevel(int level, ColorScheme colors) {
    return switch (level) {
      0 => colors.surfaceContainerHighest.withValues(alpha: 0.72),
      1 => colors.primary.withValues(alpha: 0.26),
      2 => colors.primary.withValues(alpha: 0.48),
      3 => colors.primary.withValues(alpha: 0.74),
      _ => colors.primary,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final today = ReadingAnalytics.localDay(widget.referenceDate);
    final currentWeekStart =
        ReadingAnalytics.addDays(today, -(today.weekday - DateTime.monday));
    final firstMonday =
        ReadingAnalytics.addDays(currentWeekStart, -(_weeks - 1) * 7);

    final monthFmt = DateFormat('MMM');
    final detailFmt = DateFormat('EEE, MMM d');
    final selectedDay = _selectedDay;
    final selectedMinutes =
        selectedDay == null ? 0 : (widget.dailyMinutes[selectedDay] ?? 0);

    final monthLabels = List<String>.filled(_weeks, '');
    int? lastMonth;
    for (var w = 0; w < _weeks; w++) {
      final weekDate = ReadingAnalytics.addDays(firstMonday, w * 7);
      if (lastMonth == null || weekDate.month != lastMonth) {
        monthLabels[w] = monthFmt.format(weekDate);
        lastMonth = weekDate.month;
      }
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Reading Activity',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                Text(
                  'Last 12 weeks',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, constraints) {
                const labelWidth = 18.0;
                const gap = 3.0;
                final available =
                    math.max(120.0, constraints.maxWidth - labelWidth - 6);
                final cellSize =
                    ((available - gap * (_weeks - 1)) / _weeks).clamp(10.0, 26.0);

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsetsDirectional.only(
                        start: labelWidth + 6,
                      ),
                      child: Row(
                        children: [
                          for (var w = 0; w < _weeks; w++)
                            SizedBox(
                              width: cellSize + (w < _weeks - 1 ? gap : 0),
                              child: Text(
                                monthLabels[w],
                                maxLines: 1,
                                softWrap: false,
                                overflow: TextOverflow.visible,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontSize: 10,
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: labelWidth,
                          child: Column(
                            children: [
                              for (var d = 0; d < 7; d++)
                                SizedBox(
                                  height: cellSize + (d < 6 ? gap : 0),
                                  child: Align(
                                    alignment: AlignmentDirectional.centerStart,
                                    child: Text(
                                      _weekdayLabels[d],
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                        fontSize: 9.5,
                                        color: colors.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        for (var w = 0; w < _weeks; w++)
                          Padding(
                            padding: EdgeInsetsDirectional.only(
                              end: w < _weeks - 1 ? gap : 0,
                            ),
                            child: Column(
                              children: [
                                for (var d = 0; d < 7; d++)
                                  Padding(
                                    padding: EdgeInsets.only(
                                      bottom: d < 6 ? gap : 0,
                                    ),
                                    child: _buildCell(
                                      day: ReadingAnalytics.addDays(
                                        firstMonday,
                                        w * 7 + d,
                                      ),
                                      today: today,
                                      size: cellSize,
                                      colors: colors,
                                      detailFmt: detailFmt,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    selectedDay == null
                        ? 'Tap a day to inspect'
                        : selectedMinutes > 0
                            ? '${detailFmt.format(selectedDay)} · '
                                '${ReadingAnalytics.formatMinutes(selectedMinutes)}'
                                '${selectedMinutes >= widget.dailyGoalMinutes ? ' · Goal met' : ''}'
                            : '${detailFmt.format(selectedDay)} · No reading',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: selectedDay != null && selectedMinutes > 0
                          ? colors.onSurface
                          : colors.onSurfaceVariant,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Less',
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontSize: 10,
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 4),
                for (var level = 0; level <= 4; level++)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 3),
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: _colorForLevel(level, colors),
                        borderRadius: BorderRadius.circular(2.5),
                      ),
                    ),
                  ),
                Text(
                  'More',
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontSize: 10,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCell({
    required DateTime day,
    required DateTime today,
    required double size,
    required ColorScheme colors,
    required DateFormat detailFmt,
  }) {
    final isFuture = day.isAfter(today);
    final minutes = isFuture ? 0 : (widget.dailyMinutes[day] ?? 0);
    final level = isFuture ? 0 : _levelForMinutes(minutes);
    final isSelected = _selectedDay == day;
    final isToday = day == today;

    final cellColor = isFuture
        ? colors.surfaceContainerLow.withValues(alpha: 0.45)
        : _colorForLevel(level, colors);

    final label = isFuture
        ? '${detailFmt.format(day)}, upcoming'
        : '${detailFmt.format(day)}, $minutes minutes read';

    return Semantics(
      button: !isFuture,
      label: label,
      selected: isSelected,
      child: Tooltip(
        message: isFuture
            ? detailFmt.format(day)
            : '${detailFmt.format(day)}: $minutes min',
        child: GestureDetector(
          onTap: isFuture
              ? null
              : () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _selectedDay = isSelected ? null : day;
                  });
                },
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: cellColor,
              borderRadius: BorderRadius.circular(3.5),
              border: isSelected
                  ? Border.all(color: colors.onSurface, width: 1.5)
                  : isToday
                      ? Border.all(color: colors.primary, width: 1.2)
                      : null,
            ),
          ),
        ),
      ),
    );
  }
}

/// 7-day reading minutes bar chart with a dashed daily target reference line.
class WeeklyBarChart extends StatelessWidget {
  const WeeklyBarChart({
    super.key,
    required this.points,
    required this.dailyGoalMinutes,
  });

  final List<DailyReadingPoint> points;
  final int dailyGoalMinutes;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dayFmt = DateFormat('E');

    var maxMinutes = math.max(10, dailyGoalMinutes);
    var totalWeekMinutes = 0;
    for (final pt in points) {
      totalWeekMinutes += pt.minutes;
      if (pt.minutes > maxMinutes) {
        maxMinutes = pt.minutes;
      }
    }
    final chartMax = (maxMinutes * 1.15).ceilToDouble();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Last 7 Days',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                Text(
                  ReadingAnalytics.formatMinutes(totalWeekMinutes),
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: colors.primary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 132,
              child: CustomPaint(
                painter: _WeeklyBarPainter(
                  points: points,
                  maxValue: chartMax,
                  goalMinutes: dailyGoalMinutes,
                  barColor: colors.primary,
                  barPartialColor: colors.primary.withValues(alpha: 0.58),
                  trackColor: colors.surfaceContainerHighest.withValues(alpha: 0.5),
                  goalLineColor: colors.onSurfaceVariant.withValues(alpha: 0.55),
                  labelStyle: (theme.textTheme.labelSmall ?? const TextStyle())
                      .copyWith(
                    color: colors.onSurfaceVariant,
                    fontSize: 10.5,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                  valueStyle: (theme.textTheme.labelSmall ?? const TextStyle())
                      .copyWith(
                    color: colors.onSurface,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                  dayLabels: [
                    for (final pt in points)
                      dayFmt.format(pt.date).substring(0, 1),
                  ],
                ),
                child: const SizedBox.expand(),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Dashed line marks your ${dailyGoalMinutes}m daily goal.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeeklyBarPainter extends CustomPainter {
  const _WeeklyBarPainter({
    required this.points,
    required this.maxValue,
    required this.goalMinutes,
    required this.barColor,
    required this.barPartialColor,
    required this.trackColor,
    required this.goalLineColor,
    required this.labelStyle,
    required this.valueStyle,
    required this.dayLabels,
  });

  final List<DailyReadingPoint> points;
  final double maxValue;
  final int goalMinutes;
  final Color barColor;
  final Color barPartialColor;
  final Color trackColor;
  final Color goalLineColor;
  final TextStyle labelStyle;
  final TextStyle valueStyle;
  final List<String> dayLabels;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty || maxValue <= 0) return;

    const topPadding = 18.0;
    const bottomPadding = 22.0;
    final chartHeight = math.max(10.0, size.height - topPadding - bottomPadding);
    final count = points.length;
    final slotWidth = size.width / count;
    final barWidth = math.min(28.0, slotWidth * 0.56);

    final trackPaint = Paint()..color = trackColor;

    // Dashed goal line.
    if (goalMinutes > 0 && goalMinutes <= maxValue) {
      final goalY =
          topPadding + chartHeight * (1.0 - (goalMinutes / maxValue));
      final goalPaint = Paint()
        ..color = goalLineColor
        ..strokeWidth = 1.2;
      const dashWidth = 5.0;
      const dashGap = 4.0;
      var x = 0.0;
      while (x < size.width) {
        canvas.drawLine(
          Offset(x, goalY),
          Offset(math.min(x + dashWidth, size.width), goalY),
          goalPaint,
        );
        x += dashWidth + dashGap;
      }
    }

    for (var i = 0; i < count; i++) {
      final pt = points[i];
      final centerX = slotWidth * i + slotWidth / 2;
      final left = centerX - barWidth / 2;

      // Subtle background column track.
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left, topPadding, barWidth, chartHeight),
          const Radius.circular(6),
        ),
        trackPaint,
      );

      final ratio = (pt.minutes / maxValue).clamp(0.0, 1.0);
      if (pt.minutes > 0) {
        final barHeight = math.max(4.0, chartHeight * ratio);
        final top = topPadding + chartHeight - barHeight;
        final barPaint = Paint()
          ..color = pt.minutes >= goalMinutes ? barColor : barPartialColor;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(left, top, barWidth, barHeight),
            const Radius.circular(6),
          ),
          barPaint,
        );

        final valuePainter = TextPainter(
          text: TextSpan(text: '${pt.minutes}m', style: valueStyle),
          textDirection: TextDirection.ltr,
        )..layout();
        valuePainter.paint(
          canvas,
          Offset(centerX - valuePainter.width / 2, math.max(0, top - 15)),
        );
      }

      final dayPainter = TextPainter(
        text: TextSpan(text: dayLabels[i], style: labelStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      dayPainter.paint(
        canvas,
        Offset(
          centerX - dayPainter.width / 2,
          topPadding + chartHeight + 6,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WeeklyBarPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.maxValue != maxValue ||
        oldDelegate.goalMinutes != goalMinutes ||
        oldDelegate.barColor != barColor ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.goalLineColor != goalLineColor;
  }
}
