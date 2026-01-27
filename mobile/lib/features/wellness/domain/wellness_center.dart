class WellnessCenter {
  const WellnessCenter({
    required this.id,
    required this.name,
    this.description,
    this.location,
    this.contact,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String? description;
  final Map<String, dynamic>? location;
  final Map<String, dynamic>? contact;
  final DateTime createdAt;

  factory WellnessCenter.fromJson(Map<String, dynamic> json) {
    return WellnessCenter(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      description: json['description'] as String?,
      location: (json['location'] as Map<String, dynamic>?),
      contact: (json['contact'] as Map<String, dynamic>?),
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}

