import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/chat_repository.dart';
import '../../domain/chat_session.dart';

final chatSessionsControllerProvider =
    AsyncNotifierProvider<ChatSessionsController, List<ChatSession>>(
      ChatSessionsController.new,
    );

class ChatSessionsController extends AsyncNotifier<List<ChatSession>> {
  ChatRepository get _repository => ref.watch(chatRepositoryProvider);
  static const _deletedKey = 'deleted_chat_sessions';

  @override
  Future<List<ChatSession>> build() async {
    final deleted = await _loadDeleted();
    final sessions = await _repository.fetchSessions();
    return sessions.where((s) => !deleted.contains(s.id)).toList();
  }

  Future<ChatSession> createSession(String title) async {
    final newSession = await _repository.createSession(title);
    final deleted = await _loadDeleted();
    if (deleted.remove(newSession.id)) {
      await _saveDeleted(deleted);
    }
    final previous = state.valueOrNull ?? const <ChatSession>[];
    state = AsyncValue.data([newSession, ...previous]);
    return newSession;
  }

  Future<void> deleteSession(String id) async {
    final previous = state.valueOrNull ?? const <ChatSession>[];
    final filtered = previous.where((s) => s.id != id).toList();
    state = AsyncValue.data(filtered);
    final deleted =
        await _loadDeleted()
          ..add(id);
    await _saveDeleted(deleted);
    try {
      await _repository.deleteSession(id);
    } catch (e) {
      // Mantiene borrado local; si hace falta, burbujea para notificar UI.
      rethrow;
    }
  }

  Future<Set<String>> _loadDeleted() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_deletedKey)?.toSet() ?? <String>{};
  }

  Future<void> _saveDeleted(Set<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_deletedKey, ids.toList());
  }
}
