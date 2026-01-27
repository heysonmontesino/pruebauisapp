class UserGroup {
  const UserGroup({
    required this.id,
    required this.name,
    required this.subject,
    required this.studentCount,
    required this.ownerEmail,
  });

  final String id;
  final String name;
  final String? subject;
  final int studentCount;
  final String ownerEmail;

  factory UserGroup.fromJson(Map<String, dynamic> json) {
    return UserGroup(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      subject: json['subject'] as String?,
      studentCount: (json['student_count'] as num?)?.toInt() ?? 0,
      ownerEmail: json['owner_email'] as String? ?? '',
    );
  }
}
