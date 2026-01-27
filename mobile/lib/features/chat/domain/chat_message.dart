class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.role,
    required this.content,
    required this.createdAt,
    this.attachments = const [],
    this.coinsDelta = 0,
  });

  final String id;
  final String role;
  final String content;
  final DateTime createdAt;
  final List<String> attachments;
  final int coinsDelta;

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id'] as String,
      role: json['role'] as String? ?? 'assistant',
      content: json['content'] as String? ?? '',
      createdAt: DateTime.parse(json['created_at'] as String),
      attachments: ((json['attachments'] as List?) ?? []).map((e) => e.toString()).toList(),
      coinsDelta: (json['coins_delta'] as num?)?.toInt() ?? 0,
    );
  }
}

