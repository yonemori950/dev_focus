import 'package:flutter/material.dart';

import '../models/focus_record.dart';

/// Weekly horizontal bar chart with goal line, tick marks per pomodoro,
/// right-end labels, and summary metrics.
class WeeklyChart extends StatelessWidget {
  final List<FocusRecord> week; // Monday..Sunday
  final List<FocusRecord> previousWeek; // Monday..Sunday
  final int weeklyGoalMinutes; // e.g., 15h = 900
  final bool showSummary; // allow hiding external summary if embedding custom footer

  const WeeklyChart({
    super.key,
    required this.week,
    required this.previousWeek,
    this.weeklyGoalMinutes = 15 * 60,
    this.showSummary = true,
  });

  int get _totalMinutes => week.fold(0, (sum, r) => sum + r.focusedMinutes);
  int get _previousTotalMinutes => previousWeek.fold(0, (sum, r) => sum + r.focusedMinutes);

  @override
  Widget build(BuildContext context) {
    final Color barColor = Theme.of(context).colorScheme.primary;
    final Color subText = Colors.white70;
    final double rowHeight = 28;
    final double dayLabelWidth = 28;
    final double rightLabelWidth = 120;
    final int maxDayMinutes = week.fold(0, (m, r) => r.focusedMinutes > m ? r.focusedMinutes : m);
    final int scaleMax = [weeklyGoalMinutes, maxDayMinutes].reduce((a, b) => a > b ? a : b);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildRows(context, barColor, subText, rowHeight, dayLabelWidth, rightLabelWidth, scaleMax),
        const SizedBox(height: 8),
        if (showSummary) _buildSummary(context),
      ],
    );
  }

  Widget _buildRows(
    BuildContext context,
    Color barColor,
    Color subText,
    double rowHeight,
    double dayLabelWidth,
    double rightLabelWidth,
    int scaleMax,
  ) {
    final List<String> dayLabels = ['月', '火', '水', '木', '金', '土', '日'];
    return LayoutBuilder(
      builder: (context, constraints) {
        final double chartWidth = constraints.maxWidth - dayLabelWidth - rightLabelWidth - 16;
        final double goalX = (weeklyGoalMinutes / scaleMax).clamp(0.0, 1.0) * chartWidth;

        return Column(
          children: [
            for (int i = 0; i < 7; i++)
              SizedBox(
                height: rowHeight,
                child: Row(
                  children: [
                    SizedBox(
                      width: dayLabelWidth,
                      child: Text(dayLabels[i], style: const TextStyle(color: Colors.white70)),
                    ),
                    Expanded(
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          // Background track
                          Container(
                            height: 12,
                            decoration: BoxDecoration(
                              color: Colors.white10,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                          // Goal line
                          Positioned(
                            left: goalX,
                            top: 0,
                            bottom: 0,
                            child: Container(width: 2, color: Colors.white24),
                          ),
                          // Filled bar
                          LayoutBuilder(
                            builder: (context, c) {
                              final rec = week[i];
                              final double w = ((rec.focusedMinutes / scaleMax).clamp(0.0, 1.0)) * chartWidth;
                              return Stack(
                                children: [
                                  Container(
                                    width: w,
                                    height: 12,
                                    decoration: BoxDecoration(
                                      color: barColor,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                  ),
                                  // Tick marks per pomodoro
                                  if (rec.pomodoroCount > 0)
                                    Positioned.fill(
                                      child: IgnorePointer(
                                        ignoring: true,
                                        child: CustomPaint(
                                          painter: _TicksPainter(
                                            tickCount: rec.pomodoroCount,
                                            barWidth: w,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    SizedBox(
                      width: rightLabelWidth,
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: Text(
                          '${_fmtMinutes(week[i].focusedMinutes)}（${week[i].pomodoroCount}回）',
                          style: TextStyle(color: subText),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildSummary(BuildContext context) {
    final int total = _totalMinutes;
    final int prev = _previousTotalMinutes;
    final int diff = total - prev;
    final double ratio = weeklyGoalMinutes == 0 ? 0 : (total / weeklyGoalMinutes);
    final Color deltaColor = diff >= 0 ? const Color(0xFF4CAF50) : const Color(0xFFF44336);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('合計: ${_fmtMinutes(total)}'),
            Text('前週比: ${diff >= 0 ? '+' : ''}${_fmtMinutes(diff.abs())}', style: TextStyle(color: deltaColor)),
            Text('目標達成率: ${(ratio * 100).clamp(0, 999).toStringAsFixed(0)}%'),
          ],
        ),
        const SizedBox(height: 4),
        Align(
          alignment: Alignment.centerLeft,
          child: Text('目標ライン: ${_fmtMinutes(weeklyGoalMinutes)}'),
        ),
      ],
    );
  }

  String _fmtMinutes(int minutes) {
    final int h = minutes ~/ 60;
    final int m = minutes % 60;
    if (h == 0) return '${m}m';
    if (m == 0) return '${h}h';
    return '${h}h${m}m';
  }
}

class _TicksPainter extends CustomPainter {
  final int tickCount;
  final double barWidth; // actual filled bar width in px

  _TicksPainter({required this.tickCount, required this.barWidth});

  @override
  void paint(Canvas canvas, Size size) {
    if (tickCount <= 1 || barWidth <= 0) return;
    final Paint p = Paint()
      ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.35)
      ..strokeWidth = 1;
    final double height = size.height;
    final double step = barWidth / tickCount;
    for (int i = 1; i < tickCount; i++) {
      final double x = step * i;
      // Only draw within bar width
      if (x <= barWidth - 1) {
        canvas.drawLine(Offset(x, (height - 12) / 2), Offset(x, (height + 12) / 2), p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TicksPainter oldDelegate) {
    return oldDelegate.tickCount != tickCount || oldDelegate.barWidth != barWidth;
  }
}

