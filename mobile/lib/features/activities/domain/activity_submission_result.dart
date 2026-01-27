class ActivitySubmissionResult {
  const ActivitySubmissionResult({
    required this.submissionId,
    required this.status,
    required this.isCorrect,
    required this.awardedCoins,
  });

  final String submissionId;
  final String status;
  final bool? isCorrect;
  final int? awardedCoins;

  factory ActivitySubmissionResult.fromJson(Map<String, dynamic> json) {
    return ActivitySubmissionResult(
      submissionId: json['submission_id']?.toString() ?? '',
      status: json['status'] as String? ?? '',
      isCorrect: json['is_correct'] as bool?,
      awardedCoins: (json['awarded_coins'] as num?)?.toInt(),
    );
  }
}

