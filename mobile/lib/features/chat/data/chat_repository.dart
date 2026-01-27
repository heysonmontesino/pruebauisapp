import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_provider.dart';
import '../domain/chat_message.dart';
import '../domain/chat_session.dart';

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  final dio = ref.watch(dioProvider);
  return ChatRepository(dio);
});

class ChatRepository {
  ChatRepository(this._dio);

  final Dio _dio;

  Future<List<ChatSession>> fetchSessions() async {
    final response = await _dio.get<List<dynamic>>('/chat/sessions');
    final data = response.data ?? [];
    return data
        .map((json) => ChatSession.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<ChatSession> createSession(String title) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/chat/sessions',
      data: {'title': title},
    );
    return ChatSession.fromJson(response.data ?? <String, dynamic>{});
  }

  Future<void> deleteSession(String sessionId) async {
    await _dio.delete<void>('/chat/sessions/$sessionId');
  }

  Future<List<ChatMessage>> fetchMessages(String sessionId) async {
    final response = await _dio.get<List<dynamic>>(
      '/chat/sessions/$sessionId/messages',
    );
    final data = response.data ?? [];
    return data
        .map((json) => ChatMessage.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<ChatMessage> sendMessage({
    required String sessionId,
    required String content,
    List<String>? attachments,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/chat/sessions/$sessionId/messages',
      data: {
        'content': content,
        if (attachments != null && attachments.isNotEmpty)
          'attachments': attachments,
      },
    );
    return ChatMessage.fromJson(response.data ?? <String, dynamic>{});
  }
}
