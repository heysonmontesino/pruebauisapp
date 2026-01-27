import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/chat_repository.dart';
import '../../domain/chat_message.dart';

final chatMessagesControllerProvider = AutoDisposeAsyncNotifierProviderFamily<
  ChatMessagesController,
  List<ChatMessage>,
  String
>(ChatMessagesController.new);

class ChatMessagesController
    extends AutoDisposeFamilyAsyncNotifier<List<ChatMessage>, String> {
  ChatRepository get _repository => ref.watch(chatRepositoryProvider);

  @override
  Future<List<ChatMessage>> build(String sessionId) async {
    return _repository.fetchMessages(sessionId);
  }

  Future<void> refreshMessages() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _repository.fetchMessages(arg));
  }

  Future<void> sendMessage({
    required String content,
    List<String>? attachments,
  }) async {
    await _repository.sendMessage(
      sessionId: arg,
      content: content,
      attachments: attachments,
    );
    await refreshMessages();
  }

  Future<void> addLocalAssistantMessage(String content) async {
    final current = state.valueOrNull ?? const <ChatMessage>[];
    final local = ChatMessage(
      id: 'local-${DateTime.now().millisecondsSinceEpoch}',
      role: 'assistant',
      content: content,
      createdAt: DateTime.now(),
    );
    state = AsyncValue.data([...current, local]);
  }
}
