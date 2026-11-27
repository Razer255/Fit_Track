class Exercise {
  const Exercise({
    required this.id,
    required this.name,
    required this.force,
    required this.level,
    required this.mechanic,
    required this.equipment,
    required this.primaryMuscles,
    required this.secondaryMuscles,
    required this.instructions,
    required this.category,
    required this.images,
  });

  final String id;
  final String name;
  final String? force;
  final String level;
  final String? mechanic;
  final String equipment;
  final List<String> primaryMuscles;
  final List<String> secondaryMuscles;
  final List<String> instructions;
  final String category;
  final List<String> images;

  String get primaryMuscleLabel =>
      primaryMuscles.isEmpty ? 'full body' : primaryMuscles.join(', ');

  List<String> get imageUrls => images
      .map((path) =>
          'https://raw.githubusercontent.com/yuhonas/free-exercise-db/main/exercises/$path')
      .toList(growable: false);

  factory Exercise.fromJson(Map<String, dynamic> json) {
    return Exercise(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? 'Exercise',
      force: json['force'] as String?,
      level: json['level'] as String? ?? 'beginner',
      mechanic: json['mechanic'] as String?,
      equipment: (json['equipment'] as String?) ?? 'body only',
      primaryMuscles: (json['primaryMuscles'] as List?)
              ?.map((e) => e.toString())
              .toList(growable: false) ??
          const [],
      secondaryMuscles: (json['secondaryMuscles'] as List?)
              ?.map((e) => e.toString())
              .toList(growable: false) ??
          const [],
      instructions: (json['instructions'] as List?)
              ?.map((e) => e.toString())
              .toList(growable: false) ??
          const [],
      category: json['category'] as String? ?? 'strength',
      images: (json['images'] as List?)
              ?.map((e) => e.toString())
              .toList(growable: false) ??
          const [],
    );
  }
}
