import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/exercise.dart';

List<Exercise> _parseExercises(String rawJson) {
  final list = jsonDecode(rawJson) as List<dynamic>;
  return list
      .map((item) => Exercise.fromJson(item as Map<String, dynamic>))
      .toList(growable: false);
}

class ExerciseRepository extends ChangeNotifier {
  ExerciseRepository({this.useIsolate = true});

  final bool useIsolate;
  List<Exercise> _exercises = const [];
  List<String> _muscles = const [];
  List<String> _equipments = const [];
  bool _isLoaded = false;
  String? _loadError;

  List<Exercise> get exercises => _exercises;
  List<String> get muscles => _muscles;
  List<String> get equipments => _equipments;
  bool get isLoaded => _isLoaded;
  String? get loadError => _loadError;

  Future<void> load() async {
    if (_isLoaded) return;
    try {
      final raw = await rootBundle.loadString('assets/exercises.json');
      final parsed = (!useIsolate || kIsWeb)
          ? _parseExercises(raw)
          : await compute(_parseExercises, raw);
      final muscleSet = <String>{};
      final equipmentSet = <String>{};
      for (final ex in parsed) {
        muscleSet.addAll(ex.primaryMuscles);
        if (ex.equipment.isNotEmpty) {
          equipmentSet.add(ex.equipment);
        }
      }
      _exercises = parsed;
      _muscles = muscleSet.toList()..sort();
      _equipments = equipmentSet.toList()..sort();
      _isLoaded = true;
      _loadError = null;
      notifyListeners();
    } catch (e) {
      _loadError = 'Failed to load exercise library: $e';
      notifyListeners();
    }
  }

  List<Exercise> filter({
    String query = '',
    String? muscle,
    String? equipment,
    String? level,
  }) {
    final q = query.trim().toLowerCase();
    return _exercises.where((ex) {
      if (muscle != null &&
          muscle.isNotEmpty &&
          !ex.primaryMuscles.contains(muscle) &&
          !ex.secondaryMuscles.contains(muscle)) {
        return false;
      }
      if (equipment != null &&
          equipment.isNotEmpty &&
          ex.equipment.toLowerCase() != equipment.toLowerCase()) {
        return false;
      }
      if (level != null &&
          level.isNotEmpty &&
          ex.level.toLowerCase() != level.toLowerCase()) {
        return false;
      }
      if (q.isNotEmpty) {
        final inName = ex.name.toLowerCase().contains(q);
        final inMuscle = ex.primaryMuscles.any((m) => m.toLowerCase().contains(q));
        final inEquip = ex.equipment.toLowerCase().contains(q);
        if (!inName && !inMuscle && !inEquip) return false;
      }
      return true;
    }).toList(growable: false);
  }

  /// Finds up to [limit] exercises matching keywords in a user chat query
  /// so the AI Personal Trainer can ground workout suggestions in the library.
  List<Exercise> findMatchesForPrompt(String prompt, {int limit = 8}) {
    if (_exercises.isEmpty) return const [];
    final lower = prompt.toLowerCase();
    const keywordToMuscles = <String, List<String>>{
      'chest': ['chest'],
      'push': ['chest', 'shoulders', 'triceps'],
      'bench': ['chest', 'triceps'],
      'back': ['lats', 'middle back', 'lower back', 'traps'],
      'pull': ['lats', 'middle back', 'biceps'],
      'row': ['middle back', 'lats'],
      'leg': ['quadriceps', 'hamstrings', 'glutes', 'calves'],
      'squat': ['quadriceps', 'glutes'],
      'glute': ['glutes'],
      'hamstring': ['hamstrings'],
      'quad': ['quadriceps'],
      'shoulder': ['shoulders'],
      'delt': ['shoulders'],
      'arm': ['biceps', 'triceps', 'forearms'],
      'bicep': ['biceps'],
      'tricep': ['triceps'],
      'core': ['abdominals'],
      'ab': ['abdominals'],
      'cardio': ['quadriceps', 'calves', 'glutes'],
    };

    final targetMuscles = <String>{};
    for (final entry in keywordToMuscles.entries) {
      if (lower.contains(entry.key)) {
        targetMuscles.addAll(entry.value);
      }
    }

    final scored = <({Exercise ex, int score})>[];
    for (final ex in _exercises) {
      var score = 0;
      if (lower.contains(ex.name.toLowerCase())) score += 10;
      for (final m in ex.primaryMuscles) {
        if (targetMuscles.contains(m)) score += 4;
      }
      if (lower.contains('dumbbell') && ex.equipment == 'dumbbell') score += 3;
      if (lower.contains('barbell') && ex.equipment == 'barbell') score += 3;
      if ((lower.contains('home') || lower.contains('bodyweight')) &&
          ex.equipment == 'body only') {
        score += 3;
      }
      if (score > 0) scored.add((ex: ex, score: score));
    }

    if (scored.isEmpty) {
      // Return balanced compound staples as fallback context.
      return _exercises
          .where((e) => e.mechanic == 'compound')
          .take(limit)
          .toList(growable: false);
    }

    scored.sort((a, b) => b.score.compareTo(a.score));
    return scored.take(limit).map((e) => e.ex).toList(growable: false);
  }
}
