import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../services/activity_tracking_service.dart';
import '../theme/app_theme.dart';
import '../widgets/hourly_calorie_chart.dart';
import '../widgets/move_ring.dart';
import '../widgets/weekly_ring_strip.dart';

class SummaryScreen extends StatelessWidget {
  const SummaryScreen({
    super.key,
    required this.trackingService,
    required this.onOpenTrainerWithPrompt,
  });

  final ActivityTrackingService trackingService;
  final ValueChanged<String> onOpenTrainerWithPrompt;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: trackingService,
      builder: (context, _) {
        final profile = trackingService.profile;
        final activity = trackingService.selectedActivity;
        final selectedDate = trackingService.selectedDate;
        final dateHeader = DateFormat('EEEE, d MMM yyyy').format(selectedDate);
        final numberFmt = NumberFormat('#,###');
        final progress = activity.progressFor(profile.dailyCalorieGoal);
        final remainingKcal =
            (profile.dailyCalorieGoal - activity.activeCalories).clamp(0, 9999);

        return Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            bottom: false,
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(18, 10, 18, 110),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      _TopDateHeader(
                        dateText: dateHeader,
                        isSyncing: trackingService.isSyncingHealth,
                        onJumpToday: () =>
                            trackingService.selectDate(DateTime.now()),
                        onPickDate: () => _pickDate(context),
                        onSyncHealth: trackingService.syncWithSystemHealth,
                      ),
                      const SizedBox(height: 14),
                      WeeklyRingStrip(
                        weekDays: trackingService.currentWeekDays,
                        selectedDate: selectedDate,
                        activityForDate: trackingService.activityForDate,
                        calorieGoal: profile.dailyCalorieGoal,
                        onSelectDate: trackingService.selectDate,
                      ),
                      const SizedBox(height: 22),
                      Center(
                        child: MoveRing(
                          progress: progress,
                          size: 218,
                          strokeWidth: 30,
                          showArrow: true,
                        ),
                      ),
                      const SizedBox(height: 22),
                      const Text(
                        'Move',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      RichText(
                        text: TextSpan(
                          children: [
                            TextSpan(
                              text:
                                  '${activity.activeCalories}/${profile.dailyCalorieGoal}',
                              style: const TextStyle(
                                fontSize: 30,
                                fontWeight: FontWeight.w800,
                                color: AppColors.crimson,
                                letterSpacing: -0.6,
                              ),
                            ),
                            const TextSpan(
                              text: 'KCAL',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: AppColors.crimson,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      HourlyCalorieChart(
                        hourlyCalories: activity.hourlyCalories,
                        height: 86,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'TOTAL ${numberFmt.format(activity.totalCalories)} KCAL',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                          color: AppColors.crimson,
                        ),
                      ),
                      const SizedBox(height: 18),
                      const Divider(color: AppColors.divider, height: 1),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _BorderlessMetric(
                              label: 'Steps',
                              value: numberFmt.format(activity.steps),
                            ),
                          ),
                          Expanded(
                            child: _BorderlessMetric(
                              label: 'Distance',
                              value: activity.distanceKm.toStringAsFixed(2),
                              unit: 'KM',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: _BorderlessMetric(
                              label: 'Flights Climbed',
                              value: '${activity.flightsClimbed}',
                            ),
                          ),
                          Expanded(
                            child: _BorderlessMetric(
                              label: 'Active Minutes',
                              value: '${activity.activeMinutes}',
                              unit: 'MIN',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      _CoachNudgeStrip(
                        remainingKcal: remainingKcal,
                        onTap: () => onOpenTrainerWithPrompt(
                          remainingKcal == 0
                              ? 'I closed my Move ring today with ${activity.activeCalories} KCAL! What recovery or light gym work should I do?'
                              : 'I have $remainingKcal KCAL left to close my Move ring today (${activity.steps} steps so far). Give me a quick way to finish it.',
                        ),
                      ),
                      if (profile.simulatorMode) ...[
                        const SizedBox(height: 14),
                        _SimulatorControls(trackingService: trackingService),
                      ],
                    ]),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickDate(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: trackingService.selectedDate,
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now,
      builder: (context, child) {
        return Theme(
          data: AppTheme.oledDark.copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppColors.crimson,
              surface: AppColors.surface,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      trackingService.selectDate(picked);
    }
  }
}

class _TopDateHeader extends StatelessWidget {
  const _TopDateHeader({
    required this.dateText,
    required this.isSyncing,
    required this.onJumpToday,
    required this.onPickDate,
    required this.onSyncHealth,
  });

  final String dateText;
  final bool isSyncing;
  final VoidCallback onJumpToday;
  final VoidCallback onPickDate;
  final VoidCallback onSyncHealth;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          onTap: onJumpToday,
          child: Container(
            width: 34,
            height: 34,
            decoration: const BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.chevron_left_rounded,
              color: AppColors.textPrimary,
              size: 22,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            dateText,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        IconButton(
          tooltip: 'Pick date',
          onPressed: onPickDate,
          icon: const Icon(
            Icons.calendar_today_rounded,
            size: 19,
            color: AppColors.textPrimary,
          ),
        ),
        IconButton(
          tooltip: 'Sync Health Connect / Apple Health',
          onPressed: isSyncing ? null : onSyncHealth,
          icon: isSyncing
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.lime,
                  ),
                )
              : const Icon(
                  Icons.sync_rounded,
                  size: 21,
                  color: AppColors.textPrimary,
                ),
        ),
      ],
    );
  }
}

class _BorderlessMetric extends StatelessWidget {
  const _BorderlessMetric({
    required this.label,
    required this.value,
    this.unit,
  });

  final String label;
  final String value;
  final String? unit;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 2),
        RichText(
          text: TextSpan(
            children: [
              TextSpan(
                text: value,
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.6,
                ),
              ),
              if (unit != null)
                TextSpan(
                  text: unit,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CoachNudgeStrip extends StatelessWidget {
  const _CoachNudgeStrip({
    required this.remainingKcal,
    required this.onTap,
  });

  final int remainingKcal;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.divider),
        ),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: AppColors.lime.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                color: AppColors.lime,
                size: 17,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                remainingKcal == 0
                    ? 'Move ring closed! Tap for AI Trainer recovery advice'
                    : '$remainingKcal KCAL to close your ring · Ask AI Trainer how',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              size: 14,
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

class _SimulatorControls extends StatelessWidget {
  const _SimulatorControls({required this.trackingService});

  final ActivityTrackingService trackingService;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.science_outlined, size: 15, color: AppColors.textSecondary),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Sensor Simulator (Test Live Ring Updates)',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _SimChip(
                label: '+500 Steps',
                onTap: () =>
                    trackingService.addSimulatedActivity(stepsToAdd: 500),
              ),
              _SimChip(
                label: '+2,000 Steps',
                onTap: () =>
                    trackingService.addSimulatedActivity(stepsToAdd: 2000),
              ),
              _SimChip(
                label: '+3 Flights',
                onTap: () => trackingService.addSimulatedActivity(
                  stepsToAdd: 120,
                  flightsToAdd: 3,
                ),
              ),
              _SimChip(
                label: 'Reset Day',
                isDestructive: true,
                onTap: trackingService.resetSelectedDay,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SimChip extends StatelessWidget {
  const _SimChip({
    required this.label,
    required this.onTap,
    this.isDestructive = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      label: Text(label),
      onPressed: onTap,
      backgroundColor: AppColors.surfaceElevated,
      side: BorderSide(
        color: isDestructive
            ? AppColors.crimson.withValues(alpha: 0.45)
            : AppColors.divider,
      ),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: isDestructive ? AppColors.crimson : AppColors.textPrimary,
      ),
    );
  }
}
