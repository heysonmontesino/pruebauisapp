import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_provider.dart';
import '../domain/activity_submission_result.dart';
import '../domain/activity_summary.dart';

final activitiesRepositoryProvider = Provider<ActivitiesRepository>((ref) {
  final dio = ref.watch(dioProvider);
  return ActivitiesRepository(dio);
});

class ActivitiesRepository {
  ActivitiesRepository(this._dio);

  final Dio _dio;

  Future<List<ActivitySummary>> fetchVisibleActivities() async {
    final response = await _dio.get<List<dynamic>>('/activities/visible');
    final data = response.data ?? [];
    return data.map((json) => ActivitySummary.fromJson(json as Map<String, dynamic>)).toList();
  }

  Future<ActivitySubmissionResult> submitAnswer({
    required String activityId,
    List<int>? selectedOptions,
    String? textAnswer,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/activities/$activityId/submissions',
      data: {
        if (selectedOptions != null) 'selected': selectedOptions,
        if (textAnswer != null) 'text': textAnswer,
      },
    );
    return ActivitySubmissionResult.fromJson(response.data ?? <String, dynamic>{});
  }
}

