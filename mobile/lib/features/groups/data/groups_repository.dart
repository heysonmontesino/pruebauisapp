import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_provider.dart';
import '../domain/group.dart';

final groupsRepositoryProvider = Provider<GroupsRepository>((ref) {
  final dio = ref.watch(dioProvider);
  return GroupsRepository(dio);
});

class GroupsRepository {
  GroupsRepository(this._dio);

  final Dio _dio;

  Future<List<UserGroup>> fetchMyGroups() async {
    final response = await _dio.get<List<dynamic>>('/groups/me');
    final data = response.data ?? [];
    return data.map((json) => UserGroup.fromJson(json as Map<String, dynamic>)).toList();
  }

  Future<void> joinWithCode(String code) async {
    await _dio.post('/groups/join', data: {'code': code.trim()});
  }
}
