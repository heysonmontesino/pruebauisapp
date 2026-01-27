import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_provider.dart';
import '../domain/news_article.dart';

final newsRepositoryProvider = Provider<NewsRepository>((ref) {
  final dio = ref.watch(dioProvider);
  return NewsRepository(dio);
});

class NewsRepository {
  NewsRepository(this._dio);

  final Dio _dio;

  Future<List<NewsArticle>> fetchNews({int limit = 20}) async {
    final response = await _dio.get<List<dynamic>>(
      '/news',
      queryParameters: {
        'published': true,
        'limit': limit,
      },
    );
    final data = response.data ?? [];
    return data.map((json) => NewsArticle.fromJson(json as Map<String, dynamic>)).toList();
  }
}

