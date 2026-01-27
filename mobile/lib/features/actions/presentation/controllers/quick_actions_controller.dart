import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/quick_actions_repository.dart';
import '../../domain/quick_action.dart';

final quickActionsControllerProvider =
    AsyncNotifierProvider<QuickActionsController, List<QuickAction>>(QuickActionsController.new);

class QuickActionsController extends AsyncNotifier<List<QuickAction>> {
  late final QuickActionsRepository _repository;

  @override
  Future<List<QuickAction>> build() async {
    _repository = ref.watch(quickActionsRepositoryProvider);
    return _repository.fetchActions();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(_repository.fetchActions);
  }
}

