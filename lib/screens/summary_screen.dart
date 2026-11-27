import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../services/activity_tracking_service.dart';
import '../theme/app_theme.dart';
import '../widgets/core_arc_logo.dart';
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
        final dateHeader = DateFormat('EEE, d MMM').format(selectedDate);
        final numberFmt = NumberFormat('#,###');
        final goalKcal = profile.dailyCalorieGoal;
        final progress = activity.progressFor(goalKcal);
        final pct = (progress * 100).round();
        final isGreen = activity.isGreenFor(goalKcal);
        final ringAccent = isGreen ? AppColors.green : AppColors.crimson;
        final ringTrack = isGreen ? AppColors.greenTrack : AppColors.crimsonTrack;
        final toGreenKcal =
            (profile.greenThresholdKcal - activity.intakeCalories).clamp(0, 9999);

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
                        calorieGoal: goalKcal,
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
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Daily Kcal Intake',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: ringAccent.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: ringAccent.withValues(alpha: 0.55),
                              ),
                            ),
                            child: Text(
                              isGreen
                                  ? '$pct% · Green Zone (>=80%)'
                                  : '$pct% · Red (<80%)',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: ringAccent,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      RichText(
                        text: TextSpan(
                          children: [
                            TextSpan(
                              text:
                                  '${numberFmt.format(activity.intakeCalories)}/${numberFmt.format(goalKcal)}',
                              style: TextStyle(
                                fontSize: 30,
                                fontWeight: FontWeight.w800,
                                color: ringAccent,
                                letterSpacing: -0.6,
                              ),
                            ),
                            TextSpan(
                              text: 'KCAL',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: ringAccent,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      HourlyCalorieChart(
                        hourlyCalories: activity.hourlyIntakeCalories,
                        barColor: ringAccent,
                        ghostColor: ringTrack,
                        height: 84,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'GOAL: ${profile.goal.label.toUpperCase()} · ACTIVE BURN ${numberFmt.format(activity.activeCalories)} KCAL',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                          color: ringAccent,
                        ),
                      ),
                      const SizedBox(height: 14),
                      _IntakeQuickLogger(
                        onLogKcal: trackingService.logCalorieIntake,
                        onCustomLog: () => _showCustomIntakeDialog(context),
                        onResetIntake:
                            trackingService.resetIntakeForSelectedDay,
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
                        isGreen: isGreen,
                        toGreenKcal: toGreenKcal,
                        onTap: () => onOpenTrainerWithPrompt(
                          isGreen
                              ? 'My .CoreArc ring turned Green at $pct% (${activity.intakeCalories}/$goalKcal KCAL) for ${profile.goal.label}. Suggest a balanced dinner/snack and gym plan.'
                              : 'My .CoreArc ring is Red at $pct% (${activity.intakeCalories}/$goalKcal KCAL). I need $toGreenKcal KCAL more to reach 80% Green. Suggest healthy meals for ${profile.goal.label}.',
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

  Future<void> _showCustomIntakeDialog(BuildContext context) async {
    final controller = TextEditingController();
    final kcal = await showDialog<int>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Text(
            'Log Meal / KCAL Intake',
            style: TextStyle(color: AppColors.textPrimary),
          ),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            autofocus: true,
            style: const TextStyle(color: AppColors.textPrimary),
            decoration: const InputDecoration(
              hintText: 'Enter calories (e.g., 450)',
              suffixText: 'KCAL',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text(
                'Cancel',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.green,
                foregroundColor: Colors.black,
              ),
              onPressed: () {
                final parsed = int.tryParse(controller.text.trim());
                Navigator.of(ctx).pop(parsed);
              },
              child: const Text(
                'Add KCAL',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        );
      },
    );
    controller.dispose();
    if (kcal != null && kcal > 0) {
      await trackingService.logCalorieIntake(kcal);
    }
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
              primary: AppColors.green,
              onPrimary: Colors.black,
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
          child: const CoreArcLogo(fontSize: 21),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            dateText,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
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
                    color: AppColors.green,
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

class _IntakeQuickLogger extends StatelessWidget {
  const _IntakeQuickLogger({
    required this.onLogKcal,
    required this.onCustomLog,
    required this.onResetIntake,
  });

  final Future<void> Function(int kcal) onLogKcal;
  final VoidCallback onCustomLog;
  final Future<void> Function() onResetIntake;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _ActionPill(
          label: '+250 KCAL',
          onTap: () => onLogKcal(250),
          isPrimary: true,
        ),
        _ActionPill(
          label: '+500 KCAL',
          onTap: () => onLogKcal(500),
          isPrimary: true,
        ),
        _ActionPill(
          label: '+ Custom',
          onTap: onCustomLog,
        ),
        _ActionPill(
          label: 'Reset KCAL',
          onTap: onResetIntake,
        ),
      ],
    );
  }
}

class _ActionPill extends StatelessWidget {
  const _ActionPill({
    required this.label,
    required this.onTap,
    this.isPrimary = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      label: Text(label),
      onPressed: onTap,
      backgroundColor:
          isPrimary ? AppColors.green.withValues(alpha: 0.16) : AppColors.surface,
      side: BorderSide(
        color: isPrimary
            ? AppColors.green.withValues(alpha: 0.55)
            : AppColors.divider,
      ),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: isPrimary ? AppColors.green : AppColors.textPrimary,
      ),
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
    required this.isGreen,
    required this.toGreenKcal,
    required this.onTap,
  });

  final bool isGreen;
  final int toGreenKcal;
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
          border: Border.all(
            color: isGreen
                ? AppColors.green.withValues(alpha: 0.4)
                : AppColors.divider,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: AppColors.green.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                color: AppColors.green,
                size: 17,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                isGreen
                    ? 'Green Zone hit (>=80%)! Tap for .CoreArc AI meal & workout tips'
                    : '$toGreenKcal KCAL to turn your ring Green (80%) · Ask .CoreArc AI',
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
                  'Activity Simulator (Steps, Distance & Flights)',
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
