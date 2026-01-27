import 'package:freezed_annotation/freezed_annotation.dart';

part 'profile.freezed.dart';

@freezed
class Profile with _$Profile {
  const factory Profile({
    required String id,
    required String email,
    String? fullName,
    required String role,
    required bool active,
    required DateTime createdAt,
    required int coinsBalance,
    required int questionCredits,
    required int questionsAnswered,
    required int level,
    required double xpProgress,
    required int xpToNext,
  }) = _Profile;

  factory Profile.fromJson(Map<String, dynamic> json) {
    return Profile(
      id: json['id'] as String,
      email: json['email'] as String,
      fullName: json['full_name'] as String?,
      role: json['role'] as String,
      active: json['active'] as bool? ?? true,
      createdAt: DateTime.parse(json['created_at'] as String),
      coinsBalance: (json['coins_balance'] as num?)?.toInt() ?? 0,
      questionCredits: (json['question_credits'] as num?)?.toInt() ?? 0,
      questionsAnswered: (json['questions_answered'] as num?)?.toInt() ?? 0,
      level: (json['level'] as num?)?.toInt() ?? 1,
      xpProgress: (json['xp_progress'] as num?)?.toDouble() ?? 0,
      xpToNext: (json['xp_to_next'] as num?)?.toInt() ?? 100,
    );
  }
}

