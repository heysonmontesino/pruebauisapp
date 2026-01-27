import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_provider.dart';
import '../domain/quick_action.dart';

final quickActionsRepositoryProvider = Provider<QuickActionsRepository>((ref) {
  final dio = ref.watch(dioProvider);
  return QuickActionsRepository(dio);
});

class QuickActionsRepository {
  QuickActionsRepository(this._dio);

  final Dio _dio;

  Future<List<QuickAction>> fetchActions() async {
    final response = await _dio.get<List<dynamic>>('/config/quick-actions');
    final data = response.data ?? [];
    return data.map((json) => QuickAction.fromJson(json as Map<String, dynamic>)).toList();
  }
}

