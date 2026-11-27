import 'dart:convert';

enum FitnessGoal {
  fatLoss('Fat Loss', 'Burn calories & stay lean'),
  muscleGain('Muscle Gain', 'Hypertrophy & strength'),
  endurance('Endurance', 'Stamina & daily movement'),
  generalHealth('General Health', 'Consistent daily rings');

  const FitnessGoal(this.label, this.subtitle);
  final String label;
  final String subtitle;
}

enum TrainerTone {
  supportive('Supportive & Data-Driven', 'Encouraging, concise, metric-backed coaching'),
  strict('Direct & Intense', 'No-excuses accountability and high standards'),
  scientist('Sports Scientist', 'Biomechanics, RPE, and recovery optimization');

  const TrainerTone(this.label, this.description);
  final String label;
  final String description;
}

class UserProfile {
  const UserProfile({
    required this.name,
    required this.age,
    required this.heightCm,
    required this.weightKg,
    required this.goal,
    required this.dailyCalorieGoal,
    required this.dailyStepGoal,
    required this.trainerTone,
    required this.simulatorMode,
    required this.geminiApiKey,
    required this.geminiModel,
    required this.onboardingComplete,
  });

  factory UserProfile.defaults() => const UserProfile(
        name: 'Athlete',
        age: 26,
        heightCm: 175,
        weightKg: 72,
        goal: FitnessGoal.generalHealth,
        dailyCalorieGoal: 450,
        dailyStepGoal: 8000,
        trainerTone: TrainerTone.supportive,
        simulatorMode: true,
        geminiApiKey: '',
        geminiModel: 'gemini-2.5-flash',
        onboardingComplete: false,
      );

  final String name;
  final int age;
  final double heightCm;
  final double weightKg;
  final FitnessGoal goal;
  final int dailyCalorieGoal;
  final int dailyStepGoal;
  final TrainerTone trainerTone;
  final bool simulatorMode;
  final String geminiApiKey;
  final String geminiModel;
  final bool onboardingComplete;

  /// Estimated basal metabolic rate (Mifflin-St Jeor neutral baseline).
  int get estimatedBmrKcal =>
      ((10 * weightKg) + (6.25 * heightCm) - (5 * age) - 78).round().clamp(1100, 3200);

  /// Estimated stride length in meters based on height.
  double get strideLengthMeters => (heightCm * 0.414) / 100.0;

  /// Estimated active kcal burned per step using body mass.
  double get kcalPerStep => 0.04 * (weightKg / 70.0);

  UserProfile copyWith({
    String? name,
    int? age,
    double? heightCm,
    double? weightKg,
    FitnessGoal? goal,
    int? dailyCalorieGoal,
    int? dailyStepGoal,
    TrainerTone? trainerTone,
    bool? simulatorMode,
    String? geminiApiKey,
    String? geminiModel,
    bool? onboardingComplete,
  }) {
    return UserProfile(
      name: name ?? this.name,
      age: age ?? this.age,
      heightCm: heightCm ?? this.heightCm,
      weightKg: weightKg ?? this.weightKg,
      goal: goal ?? this.goal,
      dailyCalorieGoal: dailyCalorieGoal ?? this.dailyCalorieGoal,
      dailyStepGoal: dailyStepGoal ?? this.dailyStepGoal,
      trainerTone: trainerTone ?? this.trainerTone,
      simulatorMode: simulatorMode ?? this.simulatorMode,
      geminiApiKey: geminiApiKey ?? this.geminiApiKey,
      geminiModel: geminiModel ?? this.geminiModel,
      onboardingComplete: onboardingComplete ?? this.onboardingComplete,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'age': age,
        'heightCm': heightCm,
        'weightKg': weightKg,
        'goal': goal.name,
        'dailyCalorieGoal': dailyCalorieGoal,
        'dailyStepGoal': dailyStepGoal,
        'trainerTone': trainerTone.name,
        'simulatorMode': simulatorMode,
        'geminiApiKey': geminiApiKey,
        'geminiModel': geminiModel,
        'onboardingComplete': onboardingComplete,
      };

  String toEncodedJson() => jsonEncode(toJson());

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final defaults = UserProfile.defaults();
    return UserProfile(
      name: (json['name'] as String?)?.trim().isNotEmpty == true
          ? json['name'] as String
          : defaults.name,
      age: (json['age'] as num?)?.toInt() ?? defaults.age,
      heightCm: (json['heightCm'] as num?)?.toDouble() ?? defaults.heightCm,
      weightKg: (json['weightKg'] as num?)?.toDouble() ?? defaults.weightKg,
      goal: FitnessGoal.values.firstWhere(
        (g) => g.name == json['goal'],
        orElse: () => defaults.goal,
      ),
      dailyCalorieGoal:
          (json['dailyCalorieGoal'] as num?)?.toInt() ?? defaults.dailyCalorieGoal,
      dailyStepGoal:
          (json['dailyStepGoal'] as num?)?.toInt() ?? defaults.dailyStepGoal,
      trainerTone: TrainerTone.values.firstWhere(
        (t) => t.name == json['trainerTone'],
        orElse: () => defaults.trainerTone,
      ),
      simulatorMode: json['simulatorMode'] as bool? ?? defaults.simulatorMode,
      geminiApiKey: json['geminiApiKey'] as String? ?? '',
      geminiModel: (json['geminiModel'] as String?)?.isNotEmpty == true
          ? json['geminiModel'] as String
          : defaults.geminiModel,
      onboardingComplete: json['onboardingComplete'] as bool? ?? false,
    );
  }
}
