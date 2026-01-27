import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/wellness_repository.dart';
import '../../domain/wellness_turn.dart';

final wellnessTurnsControllerProvider =
    AsyncNotifierProvider<WellnessTurnsController, List<WellnessTurn>>(WellnessTurnsController.new);

class WellnessTurnsController extends AsyncNotifier<List<WellnessTurn>> {
  late final WellnessRepository _repository;

  @override
  Future<List<WellnessTurn>> build() async {
    _repository = ref.watch(wellnessRepositoryProvider);
    return _repository.fetchMyTurns();
  }

  Future<void> refreshTurns() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(_repository.fetchMyTurns);
  }

  Future<void> createTurn({required String centerId, required DateTime scheduledAt}) async {
    await _repository.createTurn(centerId: centerId, scheduledAt: scheduledAt);
    await refreshTurns();
  }
}

