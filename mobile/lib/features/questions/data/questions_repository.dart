import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_provider.dart';
import '../domain/question.dart';
import '../domain/question_answer_result.dart';
import '../domain/question_credits.dart';

final questionsRepositoryProvider = Provider<QuestionsRepository>((ref) {
  final dio = ref.watch(dioProvider);
  return QuestionsRepository(dio);
});

class QuestionsRepository {
  QuestionsRepository(this._dio);

  final Dio _dio;

  Future<List<Question>> fetchQuestions({String? category}) async {
    final response = await _dio.get<List<dynamic>>(
      '/questions',
      queryParameters: {
        if (category != null && category.isNotEmpty) 'category': category,
      },
    );
    final data = response.data ?? [];
    return data.map((json) => Question.fromJson(json as Map<String, dynamic>)).toList();
  }

  Future<QuestionCredits> fetchCredits() async {
    final response = await _dio.get<Map<String, dynamic>>('/questions/credits');
    return QuestionCredits.fromJson(response.data ?? <String, dynamic>{});
  }

  Future<QuestionAnswerResult> answerQuestion(String questionId, {dynamic answer}) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/questions/$questionId/answer',
      data: {'answer': answer},
    );
    return QuestionAnswerResult.fromJson(response.data ?? <String, dynamic>{});
  }

  Future<Question> createQuestion({
    required String title,
    required String body,
    required String category,
    String type = 'open',
    List<String>? options,
    int rewardCredits = 0,
    int rewardCoins = 0,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/questions',
      data: {
        'title': title,
        'body': body,
        'category': category,
        'type': type,
        'options': options,
        'reward_credits': rewardCredits,
        'reward_coins': rewardCoins,
      },
    );
    return Question.fromJson(response.data ?? <String, dynamic>{});
  }
}

