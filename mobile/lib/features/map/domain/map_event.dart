class MapEvent {
  const MapEvent({
    required this.id,
    required this.ownerId,
    this.placeId,
    required this.title,
    this.subtitle,
    this.description,
    required this.category,
    required this.startAt,
    required this.endAt,
    this.location,
    this.contact,
    this.bannerUrl,
    required this.visibility,
    required this.isFeatured,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String ownerId;
  final String? placeId;
  final String title;
  final String? subtitle;
  final String? description;
  final String category;
  final DateTime startAt;
  final DateTime endAt;
  final Map<String, dynamic>? location;
  final Map<String, dynamic>? contact;
  final String? bannerUrl;
  final String visibility;
  final bool isFeatured;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory MapEvent.fromJson(Map<String, dynamic> json) {
    return MapEvent(
      id: json['id'] as String,
      ownerId: json['owner_id'] as String,
      placeId: json['place_id'] as String?,
      title: json['title'] as String? ?? '',
      subtitle: json['subtitle'] as String?,
      description: json['description'] as String?,
      category: json['category'] as String? ?? '',
      startAt: DateTime.parse(json['start_at'] as String),
      endAt: DateTime.parse(json['end_at'] as String),
      location: (json['location'] as Map?)?.cast<String, dynamic>(),
      contact: (json['contact'] as Map?)?.cast<String, dynamic>(),
      bannerUrl: json['banner_url'] as String?,
      visibility: json['visibility'] as String? ?? 'public',
      isFeatured: json['is_featured'] as bool? ?? false,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }
}
