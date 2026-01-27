class CoinBalance {
  const CoinBalance({
    required this.balance,
    required this.lastUpdated,
  });

  final int balance;
  final DateTime lastUpdated;

  factory CoinBalance.fromJson(Map<String, dynamic> json) {
    return CoinBalance(
      balance: (json['balance'] as num?)?.toInt() ?? 0,
      lastUpdated: DateTime.parse(json['last_updated'] as String),
    );
  }
}

