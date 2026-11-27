import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/chat_message.dart';
import '../models/daily_activity.dart';
import '../models/user_profile.dart';

class StorageService {
  StorageService(this._prefs);

  static const _profileKey = 'fitring_user_profile_v1';
  static const _activityMapKey = 'fitring_daily_activity_v1';
  static const _pedometerBaselineKey = 'fitring_pedometer_baseline_v1';
  static const _chatHistoryKey = 'fitring_trainer_chat_v1';

  final SharedPreferences _prefs;

  UserProfile loadProfile() {
    final raw = _prefs.getString(_profileKey);
    if (raw == null || raw.isEmpty) return UserProfile.defaults();
    try {
      return UserProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return UserProfile.defaults();
    }
  }

  Future<void> saveProfile(UserProfile profile) async {
    await _prefs.setString(_profileKey, profile.toEncodedJson());
  }

  Map<String, DailyActivity> loadActivityMap() {
    final raw = _prefs.getString(_activityMapKey);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map(
        (key, value) => MapEntry(
          key,
          DailyActivity.fromJson(value as Map<String, dynamic>),
        ),
      );
    } catch (_) {
      return {};
    }
  }

  Future<void> saveActivityMap(Map<String, DailyActivity> map) async {
    final encoded = jsonEncode(map.map((k, v) => MapEntry(k, v.toJson())));
    await _prefs.setString(_activityMapKey, encoded);
  }

  /// Stores `{ "dateKey": "yyyy-MM-dd", "baselineBootSteps": int }`.
  Map<String, dynamic>? loadPedometerBaseline() {
    final raw = _prefs.getString(_pedometerBaselineKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Future<void> savePedometerBaseline(String dateKey, int bootSteps) async {
    await _prefs.setString(
      _pedometerBaselineKey,
      jsonEncode({'dateKey': dateKey, 'baselineBootSteps': bootSteps}),
    );
  }

  List<ChatMessage> loadChatHistory() {
    final raw = _prefs.getString(_chatHistoryKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List;
      return decoded
          .map((e) => ChatMessage.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveChatHistory(List<ChatMessage> messages) async {
    final trimmed = messages.length > 60
        ? messages.sublist(messages.length - 60)
        : messages;
    await _prefs.setString(
      _chatHistoryKey,
      jsonEncode(trimmed.map((m) => m.toJson()).toList()),
    );
  }

  Future<void> clearChatHistory() async {
    await _prefs.remove(_chatHistoryKey);
  }
}
