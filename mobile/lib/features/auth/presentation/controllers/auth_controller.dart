import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/auth_repository.dart';
import '../../domain/session.dart';

final authControllerProvider = StateNotifierProvider<AuthController, AsyncValue<Session?>>((ref) {
  final repository = ref.watch(authRepositoryProvider);
  return AuthController(repository);
});

final authSessionProvider = Provider<Session?>((ref) {
  final state = ref.watch(authControllerProvider);
  return state.maybeWhen(data: (session) => session, orElse: () => null);
});

class AuthController extends StateNotifier<AsyncValue<Session?>> {
  AuthController(this._repository) : super(const AsyncValue.loading()) {
    _restore();
  }

  final AuthRepository _repository;

  Future<void> _restore() async {
    try {
      final session = await _repository.restoreSession();
      state = AsyncValue.data(session);
    } catch (err, stack) {
      state = AsyncValue.error(err, stack);
    }
  }

  Future<void> login(String email, String password) async {
    state = const AsyncValue.loading();
    try {
      final session = await _repository.login(email: email, password: password);
      state = AsyncValue.data(session);
    } catch (err, stack) {
      state = AsyncValue.error(err, stack);
    }
  }

  Future<void> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    state = const AsyncValue.loading();
    try {
      final session = await _repository.register(
        fullName: fullName,
        email: email,
        password: password,
      );
      state = AsyncValue.data(session);
    } catch (err, stack) {
      state = AsyncValue.error(err, stack);
    }
  }

  Future<void> logout() async {
    await _repository.logout();
    state = const AsyncValue.data(null);
  }
}

