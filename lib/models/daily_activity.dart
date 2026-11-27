import 'dart:math' as math;

class DailyActivity {
  const DailyActivity({
    required this.dateKey,
    required this.activeCalories,
    required this.totalCalories,
    required this.steps,
    required this.distanceKm,
    required this.flightsClimbed,
    required this.activeMinutes,
    required this.hourlyCalories,
  });

  factory DailyActivity.empty(String dateKey, {int restingBmr = 1500}) => DailyActivity(
        dateKey: dateKey,
        activeCalories: 0,
        totalCalories: restingBmr,
        steps: 0,
        distanceKm: 0,
        flightsClimbed: 0,
        activeMinutes: 0,
        hourlyCalories: List<double>.filled(24, 0),
      );

  final String dateKey; // yyyy-MM-dd
  final int activeCalories;
  final int totalCalories;
  final int steps;
  final double distanceKm;
  final int flightsClimbed;
  final int activeMinutes;
  final List<double> hourlyCalories; // 24 hourly buckets (0..23)

  double progressFor(int calorieGoal) {
    if (calorieGoal <= 0) return 0;
    return (activeCalories / calorieGoal).clamp(0.0, 2.0);
  }

  double get peakHourlyKcal {
    if (hourlyCalories.isEmpty) return 5.0;
    final maxVal = hourlyCalories.reduce(math.max);
    return math.max(5.0, maxVal);
  }

  DailyActivity copyWith({
    String? dateKey,
    int? activeCalories,
    int? totalCalories,
    int? steps,
    double? distanceKm,
    int? flightsClimbed,
    int? activeMinutes,
    List<double>? hourlyCalories,
  }) {
    return DailyActivity(
      dateKey: dateKey ?? this.dateKey,
      activeCalories: activeCalories ?? this.activeCalories,
      totalCalories: totalCalories ?? this.totalCalories,
      steps: steps ?? this.steps,
      distanceKm: distanceKm ?? this.distanceKm,
      flightsClimbed: flightsClimbed ?? this.flightsClimbed,
      activeMinutes: activeMinutes ?? this.activeMinutes,
      hourlyCalories: hourlyCalories ?? this.hourlyCalories,
    );
  }

  Map<String, dynamic> toJson() => {
        'dateKey': dateKey,
        'activeCalories': activeCalories,
        'totalCalories': totalCalories,
        'steps': steps,
        'distanceKm': distanceKm,
        'flightsClimbed': flightsClimbed,
        'activeMinutes': activeMinutes,
        'hourlyCalories': hourlyCalories,
      };

  factory DailyActivity.fromJson(Map<String, dynamic> json) {
    final rawHourly = (json['hourlyCalories'] as List?)
            ?.map((e) => (e as num).toDouble())
            .toList() ??
        List<double>.filled(24, 0);
    final normalizedHourly = List<double>.generate(
      24,
      (i) => i < rawHourly.length ? rawHourly[i] : 0.0,
    );
    return DailyActivity(
      dateKey: json['dateKey'] as String? ?? '',
      activeCalories: (json['activeCalories'] as num?)?.toInt() ?? 0,
      totalCalories: (json['totalCalories'] as num?)?.toInt() ?? 0,
      steps: (json['steps'] as num?)?.toInt() ?? 0,
      distanceKm: (json['distanceKm'] as num?)?.toDouble() ?? 0.0,
      flightsClimbed: (json['flightsClimbed'] as num?)?.toInt() ?? 0,
      activeMinutes: (json['activeMinutes'] as num?)?.toInt() ?? 0,
      hourlyCalories: normalizedHourly,
    );
  }

  static String formatDateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}
