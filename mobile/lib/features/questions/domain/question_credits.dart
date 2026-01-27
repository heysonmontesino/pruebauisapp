class QuestionCredits {
  const QuestionCredits({
    required this.balance,
    required this.requiredForChat,
    required this.lastUpdated,
  });

  final int balance;
  final int requiredForChat;
  final DateTime lastUpdated;

  factory QuestionCredits.fromJson(Map<String, dynamic> json) {
    return QuestionCredits(
      balance: (json['balance'] as num?)?.toInt() ?? 0,
      requiredForChat: (json['required_for_chat'] as num?)?.toInt() ?? 50,
      lastUpdated: DateTime.parse(json['last_updated'] as String),
    );
  }
}

