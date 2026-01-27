import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/news_repository.dart';
import '../../domain/news_article.dart';

final newsControllerProvider =
    AsyncNotifierProvider<NewsController, List<NewsArticle>>(NewsController.new);

class NewsController extends AsyncNotifier<List<NewsArticle>> {
  late final NewsRepository _repository;

  @override
  Future<List<NewsArticle>> build() async {
    _repository = ref.watch(newsRepositoryProvider);
    return _repository.fetchNews();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(_repository.fetchNews);
  }
}

