class QuestionAnswerResult {
  const QuestionAnswerResult({
    required this.questionId,
    required this.creditsAwarded,
    required this.coinsAwarded,
    required this.newCreditBalance,
  });

  final String questionId;
  final int creditsAwarded;
  final int coinsAwarded;
  final int newCreditBalance;

  factory QuestionAnswerResult.fromJson(Map<String, dynamic> json) {
    return QuestionAnswerResult(
      questionId: json['question_id'] as String,
      creditsAwarded: (json['credits_awarded'] as num?)?.toInt() ?? 0,
      coinsAwarded: (json['coins_awarded'] as num?)?.toInt() ?? 0,
      newCreditBalance: (json['new_credit_balance'] as num?)?.toInt() ?? 0,
    );
  }
}

