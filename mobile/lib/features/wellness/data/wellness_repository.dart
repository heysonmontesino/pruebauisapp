import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_provider.dart';
import '../domain/wellness_center.dart';
import '../domain/wellness_turn.dart';

final wellnessRepositoryProvider = Provider<WellnessRepository>((ref) {
  final dio = ref.watch(dioProvider);
  return WellnessRepository(dio);
});

class WellnessRepository {
  WellnessRepository(this._dio);

  final Dio _dio;

  Future<List<WellnessCenter>> fetchCenters() async {
    final response = await _dio.get<List<dynamic>>('/wellness/centers');
    final data = response.data ?? [];
    return data.map((json) => WellnessCenter.fromJson(json as Map<String, dynamic>)).toList();
  }

  Future<List<WellnessTurn>> fetchMyTurns() async {
    final response = await _dio.get<List<dynamic>>('/wellness/turns/me');
    final data = response.data ?? [];
    return data.map((json) => WellnessTurn.fromJson(json as Map<String, dynamic>)).toList();
  }

  Future<WellnessTurn> createTurn({required String centerId, required DateTime scheduledAt}) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/wellness/turns',
      data: {
        'center_id': centerId,
        'scheduled_at': scheduledAt.toIso8601String(),
      },
    );
    return WellnessTurn.fromJson(response.data ?? <String, dynamic>{});
  }
}

