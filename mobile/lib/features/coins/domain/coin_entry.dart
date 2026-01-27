class CoinEntry {
  const CoinEntry({
    required this.id,
    required this.delta,
    required this.reason,
    required this.createdAt,
    this.activityId,
  });

  final String id;
  final int delta;
  final String reason;
  final DateTime createdAt;
  final String? activityId;

  factory CoinEntry.fromJson(Map<String, dynamic> json) {
    return CoinEntry(
      id: json['id'] as String,
      delta: (json['delta'] as num?)?.toInt() ?? 0,
      reason: json['reason'] as String? ?? 'Sin motivo',
      createdAt: DateTime.parse(json['created_at'] as String),
      activityId: json['activity_id'] as String?,
    );
  }
}

