class NewsArticle {
  const NewsArticle({
    required this.id,
    required this.title,
    required this.body,
    required this.category,
    this.subtitle,
    this.tag,
    this.imageUrl,
    this.thumbnailUrl,
    this.heroImageUrl,
    this.ctaUrl,
    required this.published,
    this.publishAt,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String? subtitle;
  final String body;
  final String category;
  final String? tag;
  final String? imageUrl;
  final String? thumbnailUrl;
  final String? heroImageUrl;
  final String? ctaUrl;
  final bool published;
  final DateTime? publishAt;
  final DateTime createdAt;

  factory NewsArticle.fromJson(Map<String, dynamic> json) {
    return NewsArticle(
      id: json['id'] as String,
      title: json['title'] as String? ?? '',
      subtitle: json['subtitle'] as String?,
      body: json['body'] as String? ?? '',
      category: json['category'] as String? ?? '',
      tag: json['tag'] as String?,
      imageUrl: json['image_url'] as String?,
      thumbnailUrl: json['thumbnail_url'] as String?,
      heroImageUrl: json['hero_image_url'] as String?,
      ctaUrl: json['cta_url'] as String?,
      published: json['published'] as bool? ?? false,
      publishAt: json['publish_at'] != null ? DateTime.parse(json['publish_at'] as String) : null,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}

