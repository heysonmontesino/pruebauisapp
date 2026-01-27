class Place {
  const Place({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.category,
    required this.kind,
    this.description,
    this.thumbnailUrl,
    this.heroImageUrl,
    this.location,
    this.contact,
    this.tags = const [],
    required this.isPublic,
    required this.isVerified,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String ownerId;
  final String name;
  final String category;
  final String kind;
  final String status;
  final bool isPublic;
  final bool isVerified;
  final String? description;
  final String? thumbnailUrl;
  final String? heroImageUrl;
  final Map<String, dynamic>? location;
  final Map<String, dynamic>? contact;
  final List<String> tags;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory Place.fromJson(Map<String, dynamic> json) {
    return Place(
      id: json['id'] as String,
      ownerId: json['owner_id'] as String,
      name: json['name'] as String? ?? '',
      category: json['category'] as String? ?? '',
      kind: json['kind'] as String? ?? 'store',
      status: json['status'] as String? ?? 'active',
      description: json['description'] as String?,
      thumbnailUrl: json['thumbnail_url'] as String?,
      heroImageUrl: json['hero_image_url'] as String?,
      location: (json['location'] as Map?)?.cast<String, dynamic>(),
      contact: (json['contact'] as Map?)?.cast<String, dynamic>(),
      tags:
          (json['tags'] as List<dynamic>?)?.map((e) => e.toString()).toList() ??
          const [],
      isPublic: json['is_public'] as bool? ?? true,
      isVerified: json['is_verified'] as bool? ?? false,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }
}
