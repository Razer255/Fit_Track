import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/chat_message.dart';
import '../models/daily_activity.dart';
import '../models/exercise.dart';
import '../models/user_profile.dart';
import 'exercise_repository.dart';

class TrainerReply {
  const TrainerReply({
    required this.text,
    this.suggestedExerciseNames = const [],
    this.usedOfflineFallback = false,
  });

  final String text;
  final List<String> suggestedExerciseNames;
  final bool usedOfflineFallback;
}

/// Provider-agnostic LLM interface so cloud Gemini and future on-device
/// open-source models (e.g., Gemma via flutter_gemma) share one contract.
abstract class TrainerLlmService {
  Future<TrainerReply> sendMessage({
    required String userMessage,
    required List<ChatMessage> history,
    required UserProfile profile,
    required DailyActivity todayActivity,
    required List<DailyActivity> weekHistory,
    required ExerciseRepository exercises,
  });
}

class GeminiTrainerService implements TrainerLlmService {
  GeminiTrainerService({http.Client? client})
      : _client = client ?? http.Client();

  final http.Client _client;

  @override
  Future<TrainerReply> sendMessage({
    required String userMessage,
    required List<ChatMessage> history,
    required UserProfile profile,
    required DailyActivity todayActivity,
    required List<DailyActivity> weekHistory,
    required ExerciseRepository exercises,
  }) async {
    final matchedExercises = exercises.findMatchesForPrompt(userMessage, limit: 6);
    final apiKey = profile.geminiApiKey.trim();

    if (apiKey.isEmpty) {
      return _buildOfflineCoachReply(
        userMessage: userMessage,
        profile: profile,
        todayActivity: todayActivity,
        matchedExercises: matchedExercises,
      );
    }

    final systemPrompt = _buildSystemPrompt(
      profile: profile,
      today: todayActivity,
      weekHistory: weekHistory,
      matchedExercises: matchedExercises,
    );

    final recentHistory = history.length > 10
        ? history.sublist(history.length - 10)
        : history;

    final contents = <Map<String, dynamic>>[
      for (final msg in recentHistory)
        if (!msg.isError)
          {
            'role': msg.role == ChatRole.user ? 'user' : 'model',
            'parts': [
              {'text': msg.text},
            ],
          },
      {
        'role': 'user',
        'parts': [
          {'text': userMessage},
        ],
      },
    ];

    final model = profile.geminiModel.trim().isEmpty
        ? 'gemini-2.5-flash'
        : profile.geminiModel.trim();

    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$apiKey',
    );

    final response = await _client.post(
      uri,
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode({
        'systemInstruction': {
          'parts': [
            {'text': systemPrompt},
          ],
        },
        'contents': contents,
        'generationConfig': {
          'temperature': 0.65,
          'maxOutputTokens': 700,
        },
      }),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final errBody = response.body;
      throw Exception('Gemini API error (${response.statusCode}): $errBody');
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final candidates = decoded['candidates'] as List<dynamic>?;
    if (candidates == null || candidates.isEmpty) {
      throw Exception('Gemini returned no candidates.');
    }
    final content = candidates.first['content'] as Map<String, dynamic>?;
    final parts = content?['parts'] as List<dynamic>?;
    final replyText = parts
            ?.map((p) => (p as Map<String, dynamic>)['text']?.toString() ?? '')
            .join('\n')
            .trim() ??
        '';

    if (replyText.isEmpty) {
      throw Exception('Gemini returned an empty response.');
    }

    final mentionedExercises = matchedExercises
        .where((ex) => replyText.toLowerCase().contains(ex.name.toLowerCase()))
        .map((ex) => ex.name)
        .toList(growable: false);

    return TrainerReply(
      text: replyText,
      suggestedExerciseNames: mentionedExercises.isNotEmpty
          ? mentionedExercises
          : matchedExercises.take(3).map((e) => e.name).toList(growable: false),
      usedOfflineFallback: false,
    );
  }

  String _buildSystemPrompt({
    required UserProfile profile,
    required DailyActivity today,
    required List<DailyActivity> weekHistory,
    required List<Exercise> matchedExercises,
  }) {
    final remainingKcal =
        (profile.dailyCalorieGoal - today.activeCalories).clamp(0, 9999);
    final remainingSteps =
        (profile.dailyStepGoal - today.steps).clamp(0, 99999);
    final avgWeekKcal = weekHistory.isEmpty
        ? today.activeCalories
        : (weekHistory.map((d) => d.activeCalories).reduce((a, b) => a + b) /
                weekHistory.length)
            .round();

    final exerciseCatalogSnippet = matchedExercises
        .map(
          (e) =>
              '- ${e.name} (primary: ${e.primaryMuscleLabel}, equipment: ${e.equipment}, level: ${e.level})',
        )
        .join('\n');

    return '''
You are FitRing AI, an NSCA/ACSM-informed personal trainer and movement coach inside a minimalist fitness app.

COACHING TONE: ${profile.trainerTone.label} — ${profile.trainerTone.description}.

USER PROFILE:
- Name: ${profile.name}
- Age: ${profile.age}, Height: ${profile.heightCm.round()} cm, Weight: ${profile.weightKg.toStringAsFixed(1)} kg
- Primary Goal: ${profile.goal.label} (${profile.goal.subtitle})
- Daily Move Target: ${profile.dailyCalorieGoal} KCAL | Step Target: ${profile.dailyStepGoal} steps

LIVE DAILY STATS (Today ${today.dateKey}):
- Move Ring: ${today.activeCalories}/${profile.dailyCalorieGoal} KCAL ($remainingKcal KCAL left to close ring)
- Total Burn: ${today.totalCalories} KCAL
- Steps: ${today.steps} ($remainingSteps steps left)
- Distance: ${today.distanceKm.toStringAsFixed(2)} km
- Active Minutes: ${today.activeMinutes} min | Flights Climbed: ${today.flightsClimbed}
- 7-Day Average Move: $avgWeekKcal KCAL/day

VERIFIED EXERCISES FROM IN-APP LIBRARY (prefer recommending exact names from this list when giving workouts):
$exerciseCatalogSnippet

GUIDELINES:
1. Reference the user's real numbers briefly when relevant (never invent stats).
2. Keep replies punchy, scannable, and mobile-friendly (bullet points, clear sets x reps, RPE/rest).
3. Include safety reminders if the user mentions sharp pain, dizziness, or injury.
''';
  }

  TrainerReply _buildOfflineCoachReply({
    required String userMessage,
    required UserProfile profile,
    required DailyActivity todayActivity,
    required List<Exercise> matchedExercises,
  }) {
    final remainingKcal =
        (profile.dailyCalorieGoal - todayActivity.activeCalories).clamp(0, 9999);
    final remainingSteps =
        (profile.dailyStepGoal - todayActivity.steps).clamp(0, 99999);
    final walkMinutesNeeded = (remainingKcal / 4.5).ceil().clamp(5, 90);

    final buffer = StringBuffer();
    buffer.writeln(
      'Hey ${profile.name} — here is your live coaching snapshot (Offline Mode):',
    );
    buffer.writeln();
    buffer.writeln(
      '• **Move Ring:** ${todayActivity.activeCalories}/${profile.dailyCalorieGoal} KCAL '
      '(${remainingKcal == 0 ? 'Ring closed!' : '$remainingKcal KCAL to go — about a $walkMinutesNeeded-min brisk walk or quick circuit'})',
    );
    buffer.writeln(
      '• **Steps:** ${todayActivity.steps}/${profile.dailyStepGoal} '
      '(${remainingSteps == 0 ? 'Step goal hit!' : '$remainingSteps steps left'})',
    );

    if (matchedExercises.isNotEmpty) {
      buffer.writeln();
      buffer.writeln(
        '**Recommended Session for ${profile.goal.label}:**',
      );
      for (final ex in matchedExercises.take(4)) {
        buffer.writeln(
          '• **${ex.name}** (${ex.equipment}) — 3 sets × 10–12 reps · 60s rest',
        );
      }
    }

    buffer.writeln();
    buffer.write(
      'Tip: Add your **Gemini API key** in **Profile → AI Trainer** for full conversational Gemini coaching.',
    );

    return TrainerReply(
      text: buffer.toString(),
      suggestedExerciseNames:
          matchedExercises.take(4).map((e) => e.name).toList(growable: false),
      usedOfflineFallback: true,
    );
  }
}
