class WellnessTurn {
  const WellnessTurn({
    required this.id,
    required this.centerId,
    required this.userId,
    required this.scheduledAt,
    required this.status,
    this.qrToken,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String centerId;
  final String userId;
  final DateTime scheduledAt;
  final String status;
  final String? qrToken;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory WellnessTurn.fromJson(Map<String, dynamic> json) {
    return WellnessTurn(
      id: json['id'] as String,
      centerId: json['center_id'] as String,
      userId: json['user_id'] as String,
      scheduledAt: DateTime.parse(json['scheduled_at'] as String),
      status: json['status'] as String? ?? 'waiting',
      qrToken: json['qr_token'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }
}

