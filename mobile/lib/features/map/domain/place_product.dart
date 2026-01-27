class PlaceProduct {
  const PlaceProduct({
    required this.id,
    required this.placeId,
    required this.name,
    this.description,
    this.price,
    this.imageUrl,
    this.ctaUrl,
    this.orderIndex,
    required this.createdAt,
  });

  final String id;
  final String placeId;
  final String name;
  final String? description;
  final double? price;
  final String? imageUrl;
  final String? ctaUrl;
  final double? orderIndex;
  final DateTime createdAt;

  factory PlaceProduct.fromJson(Map<String, dynamic> json) {
    return PlaceProduct(
      id: json['id'] as String,
      placeId: json['place_id'] as String,
      name: json['name'] as String? ?? '',
      description: json['description'] as String?,
      price: (json['price'] as num?)?.toDouble(),
      imageUrl: json['image_url'] as String?,
      ctaUrl: json['cta_url'] as String?,
      orderIndex: (json['order_index'] as num?)?.toDouble(),
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}
