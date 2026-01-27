class ActivitySummary {
  const ActivitySummary({
    required this.id,
    required this.title,
    required this.description,
    required this.type,
    required this.status,
    required this.coinsOnComplete,
    required this.startAt,
    required this.endAt,
    required this.createdAt,
    required this.questionText,
    required this.questionOptions,
  });

  final String id;
  final String title;
  final String? description;
  final String type;
  final String status;
  final int coinsOnComplete;
  final DateTime? startAt;
  final DateTime? endAt;
  final DateTime createdAt;
  final String questionText;
  final List<dynamic>? questionOptions;

  factory ActivitySummary.fromJson(Map<String, dynamic> json) {
    return ActivitySummary(
      id: json['id'] as String,
      title: json['title'] as String? ?? '',
      description: json['description'] as String?,
      type: json['type'] as String? ?? '',
      status: json['status'] as String? ?? '',
      coinsOnComplete: (json['coins_on_complete'] as num?)?.toInt() ?? 0,
      startAt: json['start_at'] != null ? DateTime.parse(json['start_at'] as String) : null,
      endAt: json['end_at'] != null ? DateTime.parse(json['end_at'] as String) : null,
      createdAt: DateTime.parse(json['created_at'] as String),
      questionText: json['q_text'] as String? ?? '',
      questionOptions: json['q_options'] as List<dynamic>?,
    );
  }
}

