import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/coins_repository.dart';
import '../../domain/coin_balance.dart';

final coinBalanceControllerProvider =
    AsyncNotifierProvider<CoinBalanceController, CoinBalance>(CoinBalanceController.new);

class CoinBalanceController extends AsyncNotifier<CoinBalance> {
  late final CoinsRepository _repository;

  @override
  Future<CoinBalance> build() async {
    _repository = ref.watch(coinsRepositoryProvider);
    return _repository.fetchBalance();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(_repository.fetchBalance);
  }
}

