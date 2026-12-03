import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/ai_config.dart';
import '../models/chat_message.dart';
import '../models/daily_activity.dart';
import '../models/exercise.dart';
import '../models/user_profile.dart';
import 'exercise_repository.dart';

class DailyLimitReachedException implements Exception {
  const DailyLimitReachedException();
}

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

/// Provider-agnostic LLM interface supporting secure Cloudflare Worker proxy,
/// dev-time compile-time key testing, and offline fallback.
abstract class TrainerLlmService {
  Future<TrainerReply> sendMessage({
    required String userMessage,
    required String deviceId,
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
    required String deviceId,
    required List<ChatMessage> history,
    required UserProfile profile,
    required DailyActivity todayActivity,
    required List<DailyActivity> weekHistory,
    required ExerciseRepository exercises,
  }) async {
    final matchedExercises = exercises.findMatchesForPrompt(userMessage, limit: 3);
    final proxyUrl = AiConfig.proxyUrl.trim();
    final devKey = AiConfig.devGeminiApiKey.trim();

    if (proxyUrl.isNotEmpty) {
      return _sendViaSecureProxy(
        proxyUrl: proxyUrl,
        deviceId: deviceId,
        userMessage: userMessage,
        history: history,
        profile: profile,
        todayActivity: todayActivity,
        matchedExercises: matchedExercises,
      );
    }

    if (devKey.isNotEmpty) {
      return _sendDirectCompactGemini(
        apiKey: devKey,
        userMessage: userMessage,
        history: history,
        profile: profile,
        todayActivity: todayActivity,
        matchedExercises: matchedExercises,
      );
    }

    return _buildOfflineCoachReply(
      profile: profile,
      todayActivity: todayActivity,
      matchedExercises: matchedExercises,
    );
  }

  Future<TrainerReply> _sendViaSecureProxy({
    required String proxyUrl,
    required String deviceId,
    required String userMessage,
    required List<ChatMessage> history,
    required UserProfile profile,
    required DailyActivity todayActivity,
    required List<Exercise> matchedExercises,
  }) async {
    final recentHistory = history
        .where((m) => !m.isError)
        .toList()
        .reversed
        .take(4)
        .toList()
        .reversed
        .map((m) => {'role': m.role.name, 'text': m.text})
        .toList();

    final response = await _client.post(
      Uri.parse(proxyUrl),
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode({
        'deviceId': deviceId,
        'message': userMessage,
        'tone': profile.trainerTone.label,
        'stats': {
          'goal': profile.goal.label,
          'age': profile.age,
          'kg': profile.weightKg.round(),
          'kcal': '${todayActivity.intakeCalories}/${profile.dailyCalorieGoal}',
          'steps': '${todayActivity.steps}/${profile.dailyStepGoal}',
        },
        'exercises': matchedExercises.map((e) => e.name).toList(),
        'history': recentHistory,
      }),
    );

    if (response.statusCode == 429) {
      throw const DailyLimitReachedException();
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('AI Proxy error (${response.statusCode})');
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final replyText = (decoded['reply'] as String? ?? '').trim();
    if (replyText.isEmpty) {
      throw Exception('Empty AI response.');
    }

    return TrainerReply(
      text: replyText,
      suggestedExerciseNames:
          matchedExercises.map((e) => e.name).toList(growable: false),
      usedOfflineFallback: false,
    );
  }

  Future<TrainerReply> _sendDirectCompactGemini({
    required String apiKey,
    required String userMessage,
    required List<ChatMessage> history,
    required UserProfile profile,
    required DailyActivity todayActivity,
    required List<Exercise> matchedExercises,
  }) async {
    // Ultra-compact system prompt (~50-70 input tokens) to minimize API cost.
    final exList = matchedExercises.map((e) => e.name).join(', ');
    final systemPrompt =
        'You are .CoreArc AI coach (${profile.trainerTone.label}). '
        'User: ${profile.goal.label}, ${profile.age}y, ${profile.weightKg.round()}kg. '
        'Today: KCAL ${todayActivity.intakeCalories}/${profile.dailyCalorieGoal}, '
        'Steps ${todayActivity.steps}/${profile.dailyStepGoal}. '
        '${exList.isNotEmpty ? 'Library: $exList. ' : ''}'
        'Reply in <=4 crisp bullets with sets/reps or meal tips. No fluff.';

    final recentHistory =
        history.where((m) => !m.isError).toList().reversed.take(4).toList().reversed;

    final contents = <Map<String, dynamic>>[
      for (final msg in recentHistory)
        {
          'role': msg.role == ChatRole.user ? 'user' : 'model',
          'parts': [
            {'text': msg.text.length > 350 ? msg.text.substring(0, 350) : msg.text},
          ],
        },
      {
        'role': 'user',
        'parts': [
          {'text': userMessage},
        ],
      },
    ];

    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/${profile.geminiModel}:generateContent?key=$apiKey',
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
          'temperature': 0.6,
          'maxOutputTokens': 280,
        },
      }),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Gemini API error (${response.statusCode})');
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final candidates = decoded['candidates'] as List<dynamic>?;
    final content =
        candidates?.isNotEmpty == true ? candidates!.first['content'] : null;
    final parts = (content as Map<String, dynamic>?)?['parts'] as List<dynamic>?;
    final replyText = parts
            ?.map((p) => (p as Map<String, dynamic>)['text']?.toString() ?? '')
            .join('\n')
            .trim() ??
        '';

    if (replyText.isEmpty) {
      throw Exception('Gemini returned an empty response.');
    }

    return TrainerReply(
      text: replyText,
      suggestedExerciseNames:
          matchedExercises.map((e) => e.name).toList(growable: false),
      usedOfflineFallback: false,
    );
  }

  TrainerReply _buildOfflineCoachReply({
    required UserProfile profile,
    required DailyActivity todayActivity,
    required List<Exercise> matchedExercises,
  }) {
    final pct = (todayActivity.progressFor(profile.dailyCalorieGoal) * 100).round();
    final isGreen = todayActivity.isGreenFor(profile.dailyCalorieGoal);
    final toGreen =
        (profile.greenThresholdKcal - todayActivity.intakeCalories).clamp(0, 9999);
    final toFull =
        (profile.dailyCalorieGoal - todayActivity.intakeCalories).clamp(0, 9999);

    final buffer = StringBuffer();
    buffer.writeln(
      'Hey ${profile.name} — here is your **.CoreArc** live snapshot (Offline Mode):',
    );
    buffer.writeln();
    buffer.writeln(
      '• **Daily KCAL Ring:** ${todayActivity.intakeCalories}/${profile.dailyCalorieGoal} KCAL ($pct%) — '
      '${isGreen ? 'GREEN ZONE (>=80% reached! $toFull KCAL left to 100%)' : 'RED (<80% — add ~$toGreen KCAL of balanced protein/whole foods to turn the ring Green)'}',
    );
    buffer.writeln(
      '• **Goal (${profile.goal.label}):** Auto-target **${profile.dailyCalorieGoal} KCAL/day** · ${todayActivity.steps}/${profile.dailyStepGoal} steps',
    );

    if (matchedExercises.isNotEmpty) {
      buffer.writeln();
      buffer.writeln('**Recommended Gym Session:**');
      for (final ex in matchedExercises) {
        buffer.writeln(
          '• **${ex.name}** (${ex.equipment}) — 3 sets × 10–12 reps · 60s rest',
        );
      }
    }

    return TrainerReply(
      text: buffer.toString(),
      suggestedExerciseNames:
          matchedExercises.map((e) => e.name).toList(growable: false),
      usedOfflineFallback: true,
    );
  }
}
