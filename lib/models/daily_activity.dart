import 'dart:math' as math;

class DailyActivity {
  const DailyActivity({
    required this.dateKey,
    required this.intakeCalories,
    required this.activeCalories,
    required this.totalCalories,
    required this.steps,
    required this.distanceKm,
    required this.flightsClimbed,
    required this.activeMinutes,
    required this.hourlyCalories,
    required this.hourlyIntakeCalories,
    required this.hourlySteps,
  });

  factory DailyActivity.empty(String dateKey, {int restingBmr = 1500}) =>
      DailyActivity(
        dateKey: dateKey,
        intakeCalories: 0,
        activeCalories: 0,
        totalCalories: restingBmr,
        steps: 0,
        distanceKm: 0,
        flightsClimbed: 0,
        activeMinutes: 0,
        hourlyCalories: List<double>.filled(24, 0),
        hourlyIntakeCalories: List<double>.filled(24, 0),
        hourlySteps: List<double>.filled(24, 0),
      );

  final String dateKey; // yyyy-MM-dd
  final int intakeCalories;
  final int activeCalories;
  final int totalCalories;
  final int steps;
  final double distanceKm;
  final int flightsClimbed;
  final int activeMinutes;
  final List<double> hourlyCalories; // 24 hourly active burn buckets
  final List<double> hourlyIntakeCalories; // 24 hourly kcal intake buckets
  final List<double> hourlySteps; // 24 hourly step buckets

  /// Ring progress based on daily KCAL intake vs auto-calculated daily goal.
  double progressFor(int calorieGoal) {
    if (calorieGoal <= 0) return 0;
    return (intakeCalories / calorieGoal).clamp(0.0, 2.0);
  }

  /// Ring progress based on daily steps vs step goal.
  double stepsProgressFor(int stepGoal) {
    if (stepGoal <= 0) return 0;
    return (steps / stepGoal).clamp(0.0, 2.0);
  }

  /// Ring turns Green at >= 80% of daily KCAL intake target, otherwise Red.
  bool isGreenFor(int calorieGoal) => progressFor(calorieGoal) >= 0.80;

  /// Steps ring turns Green at >= 80% of daily step target, otherwise Red.
  bool isStepsGreenFor(int stepGoal) => stepsProgressFor(stepGoal) >= 0.80;

  double get peakHourlyIntakeKcal {
    if (hourlyIntakeCalories.isEmpty) return 100.0;
    final maxVal = hourlyIntakeCalories.reduce(math.max);
    return math.max(100.0, maxVal);
  }

  DailyActivity copyWith({
    String? dateKey,
    int? intakeCalories,
    int? activeCalories,
    int? totalCalories,
    int? steps,
    double? distanceKm,
    int? flightsClimbed,
    int? activeMinutes,
    List<double>? hourlyCalories,
    List<double>? hourlyIntakeCalories,
    List<double>? hourlySteps,
  }) {
    return DailyActivity(
      dateKey: dateKey ?? this.dateKey,
      intakeCalories: intakeCalories ?? this.intakeCalories,
      activeCalories: activeCalories ?? this.activeCalories,
      totalCalories: totalCalories ?? this.totalCalories,
      steps: steps ?? this.steps,
      distanceKm: distanceKm ?? this.distanceKm,
      flightsClimbed: flightsClimbed ?? this.flightsClimbed,
      activeMinutes: activeMinutes ?? this.activeMinutes,
      hourlyCalories: hourlyCalories ?? this.hourlyCalories,
      hourlyIntakeCalories: hourlyIntakeCalories ?? this.hourlyIntakeCalories,
      hourlySteps: hourlySteps ?? this.hourlySteps,
    );
  }

  Map<String, dynamic> toJson() => {
        'dateKey': dateKey,
        'intakeCalories': intakeCalories,
        'activeCalories': activeCalories,
        'totalCalories': totalCalories,
        'steps': steps,
        'distanceKm': distanceKm,
        'flightsClimbed': flightsClimbed,
        'activeMinutes': activeMinutes,
        'hourlyCalories': hourlyCalories,
        'hourlyIntakeCalories': hourlyIntakeCalories,
        'hourlySteps': hourlySteps,
      };

  factory DailyActivity.fromJson(Map<String, dynamic> json) {
    List<double> normalize24(dynamic raw) {
      final list =
          (raw as List?)?.map((e) => (e as num).toDouble()).toList() ?? const [];
      return List<double>.generate(24, (i) => i < list.length ? list[i] : 0.0);
    }

    return DailyActivity(
      dateKey: json['dateKey'] as String? ?? '',
      intakeCalories: (json['intakeCalories'] as num?)?.toInt() ?? 0,
      activeCalories: (json['activeCalories'] as num?)?.toInt() ?? 0,
      totalCalories: (json['totalCalories'] as num?)?.toInt() ?? 0,
      steps: (json['steps'] as num?)?.toInt() ?? 0,
      distanceKm: (json['distanceKm'] as num?)?.toDouble() ?? 0.0,
      flightsClimbed: (json['flightsClimbed'] as num?)?.toInt() ?? 0,
      activeMinutes: (json['activeMinutes'] as num?)?.toInt() ?? 0,
      hourlyCalories: normalize24(json['hourlyCalories']),
      hourlyIntakeCalories: normalize24(json['hourlyIntakeCalories']),
      hourlySteps: normalize24(json['hourlySteps']),
    );
  }

  static String formatDateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}
