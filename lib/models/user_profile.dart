import 'dart:convert';

enum BiologicalSex {
  male('Male'),
  female('Female'),
  neutral('Prefer not to say');

  const BiologicalSex(this.label);
  final String label;
}

enum FitnessGoal {
  fatLoss('Fat Loss', 'Calorie deficit (-450 KCAL) to burn fat'),
  muscleGain('Muscle Gain', 'Lean surplus (+300 KCAL) for hypertrophy'),
  endurance('Endurance', 'Fueled (+200 KCAL) for stamina & cardio'),
  generalHealth('Maintenance', 'Balanced daily intake for steady health');

  const FitnessGoal(this.label, this.subtitle);
  final String label;
  final String subtitle;
}

enum TrainerTone {
  supportive('Supportive & Data-Driven', 'Encouraging, concise, metric-backed coaching'),
  strict('Direct & Intense', 'No-excuses accountability and high standards'),
  scientist('Sports Scientist', 'Biomechanics, macros, RPE & recovery focus');

  const TrainerTone(this.label, this.description);
  final String label;
  final String description;
}

class UserProfile {
  const UserProfile({
    required this.name,
    required this.sex,
    required this.age,
    required this.heightCm,
    required this.weightKg,
    required this.goal,
    required this.dailyStepGoal,
    required this.trainerTone,
    required this.simulatorMode,
    required this.geminiApiKey,
    required this.geminiModel,
    required this.onboardingComplete,
  });

  factory UserProfile.defaults() => const UserProfile(
        name: 'Athlete',
        sex: BiologicalSex.male,
        age: 26,
        heightCm: 175,
        weightKg: 72,
        goal: FitnessGoal.fatLoss,
        dailyStepGoal: 9000,
        trainerTone: TrainerTone.supportive,
        simulatorMode: true,
        geminiApiKey: '',
        geminiModel: 'gemini-2.5-flash',
        onboardingComplete: false,
      );

  final String name;
  final BiologicalSex sex;
  final int age;
  final double heightCm;
  final double weightKg;
  final FitnessGoal goal;
  final int dailyStepGoal;
  final TrainerTone trainerTone;
  final bool simulatorMode;
  final String geminiApiKey;
  final String geminiModel;
  final bool onboardingComplete;

  /// Basal Metabolic Rate using Mifflin-St Jeor equation.
  int get estimatedBmrKcal {
    final sexOffset = switch (sex) {
      BiologicalSex.male => 5,
      BiologicalSex.female => -161,
      BiologicalSex.neutral => -78,
    };
    return ((10 * weightKg) + (6.25 * heightCm) - (5 * age) + sexOffset)
        .round()
        .clamp(1100, 3200);
  }

  /// Maintenance Total Daily Energy Expenditure (moderate activity 1.45x).
  int get maintenanceTdeeKcal => (estimatedBmrKcal * 1.45).round();

  /// Automatically calculated daily KCAL intake target from age, height,
  /// weight, sex, and selected goal type (never manually entered by user).
  int get dailyCalorieGoal {
    final raw = switch (goal) {
      FitnessGoal.fatLoss => (maintenanceTdeeKcal - 450).clamp(1300, 3500),
      FitnessGoal.muscleGain => (maintenanceTdeeKcal + 300).clamp(1600, 4200),
      FitnessGoal.endurance => (maintenanceTdeeKcal + 200).clamp(1500, 4000),
      FitnessGoal.generalHealth => maintenanceTdeeKcal.clamp(1400, 3600),
    };
    return ((raw / 10).round() * 10);
  }

  /// 80% threshold required for the daily ring to turn Green.
  int get greenThresholdKcal => (dailyCalorieGoal * 0.80).round();

  /// Estimated stride length in meters based on height.
  double get strideLengthMeters => (heightCm * 0.414) / 100.0;

  /// Estimated active kcal burned per step using body mass.
  double get kcalPerStep => 0.04 * (weightKg / 70.0);

  UserProfile copyWith({
    String? name,
    BiologicalSex? sex,
    int? age,
    double? heightCm,
    double? weightKg,
    FitnessGoal? goal,
    int? dailyStepGoal,
    TrainerTone? trainerTone,
    bool? simulatorMode,
    String? geminiApiKey,
    String? geminiModel,
    bool? onboardingComplete,
  }) {
    return UserProfile(
      name: name ?? this.name,
      sex: sex ?? this.sex,
      age: age ?? this.age,
      heightCm: heightCm ?? this.heightCm,
      weightKg: weightKg ?? this.weightKg,
      goal: goal ?? this.goal,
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
        'sex': sex.name,
        'age': age,
        'heightCm': heightCm,
        'weightKg': weightKg,
        'goal': goal.name,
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
      sex: BiologicalSex.values.firstWhere(
        (s) => s.name == json['sex'],
        orElse: () => defaults.sex,
      ),
      age: (json['age'] as num?)?.toInt() ?? defaults.age,
      heightCm: (json['heightCm'] as num?)?.toDouble() ?? defaults.heightCm,
      weightKg: (json['weightKg'] as num?)?.toDouble() ?? defaults.weightKg,
      goal: FitnessGoal.values.firstWhere(
        (g) => g.name == json['goal'],
        orElse: () => defaults.goal,
      ),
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
