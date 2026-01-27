import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../data/groups_repository.dart';
import '../../domain/group.dart';

part 'groups_controller.g.dart';

@riverpod
class GroupsController extends _$GroupsController {
  late final GroupsRepository _repository = ref.read(groupsRepositoryProvider);

  @override
  FutureOr<List<UserGroup>> build() async {
    return _repository.fetchMyGroups();
  }

  Future<void> refreshGroups() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _repository.fetchMyGroups());
  }

  Future<void> joinByCode(String code) async {
    await _repository.joinWithCode(code);
    await refreshGroups();
  }
}
