import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/questions_repository.dart';
import '../../domain/question_credits.dart';

final questionCreditsControllerProvider = AsyncNotifierProvider<QuestionCreditsController, QuestionCredits>(
  QuestionCreditsController.new,
);

class QuestionCreditsController extends AsyncNotifier<QuestionCredits> {
  late final QuestionsRepository _repository;

  @override
  Future<QuestionCredits> build() async {
    _repository = ref.watch(questionsRepositoryProvider);
    return _repository.fetchCredits();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(_repository.fetchCredits);
  }
}

