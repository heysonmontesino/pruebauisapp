class ChatSession {
  const ChatSession({
    required this.id,
    required this.title,
    required this.coinsSpent,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final int coinsSpent;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory ChatSession.fromJson(Map<String, dynamic> json) {
    return ChatSession(
      id: json['id'] as String,
      title: json['title'] as String? ?? 'Chat Go',
      coinsSpent: (json['coins_spent'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }
}

