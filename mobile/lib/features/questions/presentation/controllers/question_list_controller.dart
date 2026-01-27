import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/questions_repository.dart';
import '../../domain/question.dart';

final questionListControllerProvider =
    AsyncNotifierProvider.autoDispose<QuestionListController, List<Question>>(QuestionListController.new);

class QuestionListController extends AutoDisposeAsyncNotifier<List<Question>> {
  late final QuestionsRepository _repository;
  String? _category;

  @override
  Future<List<Question>> build() async {
    _repository = ref.watch(questionsRepositoryProvider);
    return _repository.fetchQuestions();
  }

  Future<void> setCategory(String? category) async {
    _category = category;
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _repository.fetchQuestions(category: category));
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _repository.fetchQuestions(category: _category));
  }
}

