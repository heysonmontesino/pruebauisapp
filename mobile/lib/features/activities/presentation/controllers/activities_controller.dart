import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/activities_repository.dart';
import '../../domain/activity_summary.dart';

final activitiesControllerProvider =
    AsyncNotifierProvider<ActivitiesController, List<ActivitySummary>>(ActivitiesController.new);

class ActivitiesController extends AsyncNotifier<List<ActivitySummary>> {
  late final ActivitiesRepository _repository;

  @override
  Future<List<ActivitySummary>> build() async {
    _repository = ref.watch(activitiesRepositoryProvider);
    return _repository.fetchVisibleActivities();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(_repository.fetchVisibleActivities);
  }

  Future<void> submitAndRefresh({
    required ActivitySummary activity,
    List<int>? selectedOptions,
    String? textAnswer,
  }) async {
    await _repository.submitAnswer(
      activityId: activity.id,
      selectedOptions: selectedOptions,
      textAnswer: textAnswer,
    );
    await refresh();
  }
}

