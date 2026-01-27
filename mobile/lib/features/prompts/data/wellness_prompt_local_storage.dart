import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class WellnessPromptLocalStorage {
  WellnessPromptLocalStorage._(this._prefs);

  static const _key = 'wellness_prompt_responses';

  final SharedPreferences _prefs;

  static Future<WellnessPromptLocalStorage> create() async {
    final prefs = await SharedPreferences.getInstance();
    return WellnessPromptLocalStorage._(prefs);
  }

  Future<void> recordResponse(String promptId, DateTime timestamp) async {
    final map = _readMap();
    map[promptId] = timestamp.toIso8601String();
    await _prefs.setString(_key, jsonEncode(map));
  }

  Future<void> recordDismiss(String promptId, DateTime timestamp) async {
    await recordResponse('$promptId:dismiss', timestamp);
  }

  DateTime? lastResponse(String promptId) {
    final map = _readMap();
    final value = map[promptId];
    if (value == null) return null;
    return DateTime.tryParse(value);
  }

  DateTime? lastDismiss(String promptId) {
    return lastResponse('$promptId:dismiss');
  }

  Map<String, String> _readMap() {
    final raw = _prefs.getString(_key);
    if (raw == null) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map((key, value) => MapEntry(key, value.toString()));
    } catch (_) {
      return {};
    }
  }
}

