class Session {
  const Session({
    required this.token,
    required this.email,
    required this.fullName,
    required this.role,
  });

  final String token;
  final String email;
  final String fullName;
  final String role;

  factory Session.fromJson(Map<String, dynamic> json) {
    return Session(
      token: json['access_token'] as String? ?? '',
      email: json['email'] as String? ?? '',
      fullName: json['full_name'] as String? ?? '',
      role: json['role'] as String? ?? '',
    );
  }

  Map<String, String> toStorageMap() => {
        'token': token,
        'email': email,
        'fullName': fullName,
        'role': role,
      };
}

