import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/logging/app_logger.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../data/profile_repository.dart';
import '../../domain/profile.dart';

final profileControllerProvider =
    AsyncNotifierProvider<ProfileController, Profile>(ProfileController.new);

class ProfileController extends AsyncNotifier<Profile> {
  late final ProfileRepository _repository;

  @override
  Future<Profile> build() async {
    _repository = ref.watch(profileRepositoryProvider);
    final session = ref.watch(authSessionProvider);
    if (session == null) {
      throw StateError('No hay sesión activa');
    }
    return _repository.fetchProfile();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final profile = await _repository.fetchProfile();
      AppLogger.instance.i('Perfil actualizado para ${profile.email}');
      return profile;
    });
  }
}

