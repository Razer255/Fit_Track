import 'package:flutter/material.dart';

import '../models/daily_activity.dart';
import '../theme/app_theme.dart';
import 'move_ring.dart';

class WeeklyRingStrip extends StatelessWidget {
  const WeeklyRingStrip({
    super.key,
    required this.weekDays,
    required this.selectedDate,
    required this.activityForDate,
    required this.progressForActivity,
    required this.onSelectDate,
  });

  final List<DateTime> weekDays;
  final DateTime selectedDate;
  final DailyActivity Function(DateTime) activityForDate;
  final double Function(DailyActivity) progressForActivity;
  final ValueChanged<DateTime> onSelectDate;

  static const _dayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final todayOnly = DateTime(now.year, now.month, now.day);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(weekDays.length, (index) {
        final day = weekDays[index];
        final isSelected = _isSameDay(day, selectedDate);
        final isFuture = day.isAfter(todayOnly);
        final activity = activityForDate(day);
        final progress = isFuture ? 0.0 : progressForActivity(activity);

        return Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: isFuture ? null : () => onSelectDate(day),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 24,
                  height: 20,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.green
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _dayLetters[index],
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: isSelected
                          ? Colors.black
                          : isFuture
                              ? AppColors.textMuted.withValues(alpha: 0.5)
                              : AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Opacity(
                  opacity: isFuture ? 0.35 : 1.0,
                  child: MoveRing(
                    progress: progress,
                    size: 30,
                    strokeWidth: 4.5,
                    showArrow: false,
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}
