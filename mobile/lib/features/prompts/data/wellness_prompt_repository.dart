import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_provider.dart';
import '../domain/wellness_prompt.dart';

final wellnessPromptRepositoryProvider = Provider<WellnessPromptRepository>((ref) {
  final dio = ref.watch(dioProvider);
  return WellnessPromptRepository(dio);
});

class WellnessPromptRepository {
  WellnessPromptRepository(this._dio);

  final Dio _dio;

  Future<List<WellnessPrompt>> fetchPrompts(String screen) async {
    final response = await _dio.get<List<dynamic>>('/wellness/prompts', queryParameters: {'screen': screen});
    final data = response.data ?? [];
    return data.map((json) => WellnessPrompt.fromJson(json as Map<String, dynamic>)).toList();
  }

  Future<void> recordMood({required String promptId, required String moodValue}) {
    return _dio.post(
      '/wellness/moods',
      data: {
        'prompt_id': promptId,
        'mood_value': moodValue,
      },
    );
  }
}

