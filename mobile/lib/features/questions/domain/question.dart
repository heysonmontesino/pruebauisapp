class QuestionGroup {
  const QuestionGroup({required this.id, required this.name});

  final String id;
  final String name;

  factory QuestionGroup.fromJson(Map<String, dynamic> json) {
    return QuestionGroup(
      id: json['id']?.toString() ?? '',
      name: json['name'] as String? ?? '',
    );
  }
}

class Question {
  const Question({
    required this.id,
    required this.title,
    required this.body,
    required this.category,
    required this.type,
    required this.rewardCredits,
    required this.rewardCoins,
    required this.active,
    required this.createdAt,
    required this.groups,
    required this.isGlobal,
    this.options,
  });

  final String id;
  final String title;
  final String body;
  final String category;
  final String type;
  final int rewardCredits;
  final int rewardCoins;
  final bool active;
  final DateTime createdAt;
  final List<String>? options;
  final List<QuestionGroup> groups;
  final bool isGlobal;

  factory Question.fromJson(Map<String, dynamic> json) {
    return Question(
      id: json['id'] as String,
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      category: json['category'] as String? ?? '',
      type: json['type'] as String? ?? 'open',
      rewardCredits: (json['reward_credits'] as num?)?.toInt() ?? 0,
      rewardCoins: (json['reward_coins'] as num?)?.toInt() ?? 0,
      active: json['active'] as bool? ?? true,
      createdAt: DateTime.parse(json['created_at'] as String),
      options: (json['options'] as List<dynamic>?)?.map((e) => e.toString()).toList(),
      groups: (json['groups'] as List<dynamic>? ?? [])
          .map((group) => QuestionGroup.fromJson(group as Map<String, dynamic>))
          .toList(),
      isGlobal: json['is_global'] as bool? ?? true,
    );
  }
}

