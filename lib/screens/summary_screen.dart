import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../services/activity_tracking_service.dart';
import '../theme/app_theme.dart';
import '../widgets/core_arc_logo.dart';
import '../widgets/hourly_calorie_chart.dart';
import '../widgets/move_ring.dart';
import '../widgets/ring_center_emblem.dart';
import '../widgets/weekly_ring_strip.dart';

class SummaryScreen extends StatefulWidget {
  const SummaryScreen({
    super.key,
    required this.trackingService,
    required this.onOpenTrainerWithPrompt,
  });

  final ActivityTrackingService trackingService;
  final ValueChanged<String> onOpenTrainerWithPrompt;

  @override
  State<SummaryScreen> createState() => _SummaryScreenState();
}

class _SummaryScreenState extends State<SummaryScreen> {
  late final PageController _ringPageController;
  final ValueNotifier<int> _ringPageNotifier = ValueNotifier<int>(0);

  @override
  void initState() {
    super.initState();
    _ringPageController = PageController();
  }

  @override
  void dispose() {
    _ringPageController.dispose();
    _ringPageNotifier.dispose();
    super.dispose();
  }

  void _goToRingPage(int index) {
    if (_ringPageNotifier.value == index) return;
    _ringPageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.trackingService,
      builder: (context, _) {
        final profile = widget.trackingService.profile;
        final activity = widget.trackingService.selectedActivity;
        final selectedDate = widget.trackingService.selectedDate;
        final dateHeader = DateFormat('EEE, d MMM').format(selectedDate);
        final numberFmt = NumberFormat('#,###');

        final goalKcal = profile.dailyCalorieGoal;
        final goalSteps = profile.dailyStepGoal;
        final kcalProgress = activity.progressFor(goalKcal);
        final stepsProgress = activity.stepsProgressFor(goalSteps);

        final pct = (kcalProgress * 100).round();
        final toGreenKcal =
            (profile.greenThresholdKcal - activity.intakeCalories).clamp(0, 9999);
        final toGreenSteps =
            ((goalSteps * 0.80).round() - activity.steps).clamp(0, 99999);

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
                        onJumpToday: () =>
                            widget.trackingService.selectDate(DateTime.now()),
                        onPickDate: () => _pickDate(context),
                      ),
                      const SizedBox(height: 14),
                      ValueListenableBuilder<int>(
                        valueListenable: _ringPageNotifier,
                        builder: (context, activeIndex, _) {
                          final isStepsMode = activeIndex == 1;
                          return WeeklyRingStrip(
                            weekDays: widget.trackingService.currentWeekDays,
                            selectedDate: selectedDate,
                            activityForDate:
                                widget.trackingService.activityForDate,
                            progressForActivity: (dayActivity) => isStepsMode
                                ? dayActivity.stepsProgressFor(goalSteps)
                                : dayActivity.progressFor(goalKcal),
                            onSelectDate: widget.trackingService.selectDate,
                          );
                        },
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        height: 226,
                        child: ScrollConfiguration(
                          behavior: const MaterialScrollBehavior().copyWith(
                            dragDevices: {
                              PointerDeviceKind.touch,
                              PointerDeviceKind.mouse,
                              PointerDeviceKind.trackpad,
                            },
                          ),
                          child: PageView(
                            controller: _ringPageController,
                            physics: const PageScrollPhysics(),
                            onPageChanged: (index) {
                              _ringPageNotifier.value = index;
                            },
                            children: [
                              _KeepAliveRingPage(
                                child: MoveRing(
                                  progress: kcalProgress,
                                  size: 218,
                                  strokeWidth: 30,
                                  showArrow: true,
                                  centerChild: const RingCenterEmblem(
                                    type: RingEmblemType.flame,
                                    size: 56,
                                  ),
                                ),
                              ),
                              _KeepAliveRingPage(
                                child: MoveRing(
                                  progress: stepsProgress,
                                  size: 218,
                                  strokeWidth: 30,
                                  showArrow: true,
                                  centerChild: const RingCenterEmblem(
                                    type: RingEmblemType.runner,
                                    size: 56,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      ValueListenableBuilder<int>(
                        valueListenable: _ringPageNotifier,
                        builder: (context, activeIndex, _) {
                          return _RingPagerIndicator(
                            activeIndex: activeIndex,
                            onSelect: _goToRingPage,
                          );
                        },
                      ),
                      const SizedBox(height: 16),
                      ValueListenableBuilder<int>(
                        valueListenable: _ringPageNotifier,
                        builder: (context, activeIndex, _) {
                          final isStepsMode = activeIndex == 1;
                          final activeProgress =
                              isStepsMode ? stepsProgress : kcalProgress;
                          final isGreen = activeProgress >= 0.80;
                          final ringAccent =
                              isGreen ? AppColors.green : AppColors.crimson;
                          final ringTrack = isGreen
                              ? AppColors.greenTrack
                              : AppColors.crimsonTrack;

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isStepsMode
                                    ? 'Steps Meter'
                                    : 'Daily Kcal Intake',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              RichText(
                                text: TextSpan(
                                  children: [
                                    TextSpan(
                                      text: isStepsMode
                                          ? '${numberFmt.format(activity.steps)}/${numberFmt.format(goalSteps)}'
                                          : '${numberFmt.format(activity.intakeCalories)}/${numberFmt.format(goalKcal)}',
                                      style: TextStyle(
                                        fontSize: 30,
                                        fontWeight: FontWeight.w800,
                                        color: ringAccent,
                                        letterSpacing: -0.6,
                                      ),
                                    ),
                                    TextSpan(
                                      text: isStepsMode ? 'STEPS' : 'KCAL',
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
                                hourlyCalories: isStepsMode
                                    ? activity.hourlySteps
                                    : activity.hourlyIntakeCalories,
                                barColor: ringAccent,
                                ghostColor: ringTrack,
                                unitLabel: isStepsMode ? 'STEPS' : 'KCAL',
                                minPeakValue: isStepsMode ? 500.0 : 100.0,
                                height: 84,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                isStepsMode
                                    ? 'STEP GOAL: ${numberFmt.format(goalSteps)} · DISTANCE ${activity.distanceKm.toStringAsFixed(2)} KM'
                                    : 'GOAL: ${profile.goal.label.toUpperCase()} · ACTIVE BURN ${numberFmt.format(activity.activeCalories)} KCAL',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.4,
                                  color: ringAccent,
                                ),
                              ),
                              const SizedBox(height: 14),
                              if (isStepsMode)
                                _StepsQuickLogger(
                                  onAddSteps: (steps) => widget.trackingService
                                      .addSimulatedActivity(stepsToAdd: steps),
                                  onAddFlights: () => widget.trackingService
                                      .addSimulatedActivity(
                                    stepsToAdd: 120,
                                    flightsToAdd: 3,
                                  ),
                                  onResetSteps: widget.trackingService
                                      .resetStepsForSelectedDay,
                                )
                              else
                                _IntakeQuickLogger(
                                  onLogKcal:
                                      widget.trackingService.logCalorieIntake,
                                  onCustomLog: () =>
                                      _showCustomIntakeDialog(context),
                                  onResetIntake: widget.trackingService
                                      .resetIntakeForSelectedDay,
                                ),
                              const SizedBox(height: 18),
                              const Divider(
                                  color: AppColors.divider, height: 1),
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
                                      value: activity.distanceKm
                                          .toStringAsFixed(2),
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
                                label: isStepsMode
                                    ? (isGreen
                                        ? 'Steps ring Green (>=80%)! Tap for .CoreArc AI recovery tips'
                                        : '$toGreenSteps steps to turn Steps ring Green (80%) · Ask .CoreArc AI')
                                    : (isGreen
                                        ? 'Green Zone hit (>=80%)! Tap for .CoreArc AI meal & workout tips'
                                        : '$toGreenKcal KCAL to turn your ring Green (80%) · Ask .CoreArc AI'),
                                onTap: () => widget.onOpenTrainerWithPrompt(
                                  isStepsMode
                                      ? 'I have ${activity.steps}/$goalSteps steps today (${activity.distanceKm.toStringAsFixed(2)} km). Suggest a quick way to hit my daily step and fitness goal.'
                                      : (isGreen
                                          ? 'My .CoreArc ring turned Green at $pct% (${activity.intakeCalories}/$goalKcal KCAL) for ${profile.goal.label}. Suggest a balanced dinner/snack and gym plan.'
                                          : 'My .CoreArc ring is Red at $pct% (${activity.intakeCalories}/$goalKcal KCAL). I need $toGreenKcal KCAL more to reach 80% Green. Suggest healthy meals for ${profile.goal.label}.'),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                      if (profile.simulatorMode) ...[
                        const SizedBox(height: 14),
                        _SimulatorControls(trackingService: widget.trackingService),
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
      await widget.trackingService.logCalorieIntake(kcal);
    }
  }

  Future<void> _pickDate(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: widget.trackingService.selectedDate,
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
      widget.trackingService.selectDate(picked);
    }
  }
}

class _KeepAliveRingPage extends StatefulWidget {
  const _KeepAliveRingPage({required this.child});

  final Widget child;

  @override
  State<_KeepAliveRingPage> createState() => _KeepAliveRingPageState();
}

class _KeepAliveRingPageState extends State<_KeepAliveRingPage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Center(child: widget.child);
  }
}

class _RingPagerIndicator extends StatelessWidget {
  const _RingPagerIndicator({
    required this.activeIndex,
    required this.onSelect,
  });

  final int activeIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _PagerLabel(
          label: 'KCAL',
          active: activeIndex == 0,
          onTap: () => onSelect(0),
        ),
        const SizedBox(width: 10),
        _PagerDot(active: activeIndex == 0, onTap: () => onSelect(0)),
        const SizedBox(width: 6),
        _PagerDot(active: activeIndex == 1, onTap: () => onSelect(1)),
        const SizedBox(width: 10),
        _PagerLabel(
          label: 'STEPS',
          active: activeIndex == 1,
          onTap: () => onSelect(1),
        ),
      ],
    );
  }
}

class _PagerDot extends StatelessWidget {
  const _PagerDot({required this.active, required this.onTap});

  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: active ? 16 : 6,
        height: 6,
        decoration: BoxDecoration(
          color: active ? AppColors.green : AppColors.textMuted,
          borderRadius: BorderRadius.circular(3),
        ),
      ),
    );
  }
}

class _PagerLabel extends StatelessWidget {
  const _PagerLabel({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
          color: active ? AppColors.textPrimary : AppColors.textMuted,
        ),
      ),
    );
  }
}

class _TopDateHeader extends StatelessWidget {
  const _TopDateHeader({
    required this.dateText,
    required this.onJumpToday,
    required this.onPickDate,
  });

  final String dateText;
  final VoidCallback onJumpToday;
  final VoidCallback onPickDate;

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
          child: GestureDetector(
            onTap: onPickDate,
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

class _StepsQuickLogger extends StatelessWidget {
  const _StepsQuickLogger({
    required this.onAddSteps,
    required this.onAddFlights,
    required this.onResetSteps,
  });

  final Future<void> Function(int steps) onAddSteps;
  final VoidCallback onAddFlights;
  final Future<void> Function() onResetSteps;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _ActionPill(
          label: '+1,000 Steps',
          onTap: () => onAddSteps(1000),
          isPrimary: true,
        ),
        _ActionPill(
          label: '+2,500 Steps',
          onTap: () => onAddSteps(2500),
          isPrimary: true,
        ),
        _ActionPill(
          label: '+3 Flights',
          onTap: onAddFlights,
        ),
        _ActionPill(
          label: 'Reset Steps',
          onTap: onResetSteps,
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
    required this.label,
    required this.onTap,
  });

  final bool isGreen;
  final String label;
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
                label,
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
