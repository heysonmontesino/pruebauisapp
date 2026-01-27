import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_provider.dart';
import '../domain/coin_balance.dart';
import '../domain/coin_entry.dart';

final coinsRepositoryProvider = Provider<CoinsRepository>((ref) {
  final dio = ref.watch(dioProvider);
  return CoinsRepository(dio);
});

class CoinsRepository {
  CoinsRepository(this._dio);

  final Dio _dio;

  Future<CoinBalance> fetchBalance() async {
    final response = await _dio.get<Map<String, dynamic>>('/coins/me');
    return CoinBalance.fromJson(response.data ?? <String, dynamic>{});
  }

  Future<List<CoinEntry>> fetchLedger({int limit = 50, int offset = 0}) async {
    final response = await _dio.get<List<dynamic>>(
      '/coins/me/ledger',
      queryParameters: {
        'limit': limit,
        'offset': offset,
      },
    );
    final data = response.data ?? [];
    return data.map((json) => CoinEntry.fromJson(json as Map<String, dynamic>)).toList();
  }
}

