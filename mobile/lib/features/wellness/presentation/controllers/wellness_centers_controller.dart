import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/wellness_repository.dart';
import '../../domain/wellness_center.dart';

final wellnessCentersControllerProvider =
    AsyncNotifierProvider<WellnessCentersController, List<WellnessCenter>>(WellnessCentersController.new);

class WellnessCentersController extends AsyncNotifier<List<WellnessCenter>> {
  late final WellnessRepository _repository;

  @override
  Future<List<WellnessCenter>> build() async {
    _repository = ref.watch(wellnessRepositoryProvider);
    return _repository.fetchCenters();
  }
}

