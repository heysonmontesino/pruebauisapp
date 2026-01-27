import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/coins_repository.dart';
import '../../domain/coin_entry.dart';

final coinLedgerControllerProvider =
    AsyncNotifierProvider<CoinLedgerController, List<CoinEntry>>(CoinLedgerController.new);

class CoinLedgerController extends AsyncNotifier<List<CoinEntry>> {
  late final CoinsRepository _repository;

  @override
  Future<List<CoinEntry>> build() async {
    _repository = ref.watch(coinsRepositoryProvider);
    return _repository.fetchLedger();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(_repository.fetchLedger);
  }
}

