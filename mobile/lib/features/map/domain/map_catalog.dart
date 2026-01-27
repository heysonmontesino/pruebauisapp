class MapCatalog {
  const MapCatalog({
    required this.placeTypes,
    required this.placeCategories,
    required this.eventCategories,
  });

  final List<String> placeTypes;
  final List<String> placeCategories;
  final List<String> eventCategories;

  factory MapCatalog.fromJson(Map<String, dynamic> json) {
    List<String> stringList(dynamic value) =>
        (value as List<dynamic>? ?? const []).map((e) => e.toString()).toList();

    return MapCatalog(
      placeTypes: stringList(json['place_types']),
      placeCategories: stringList(json['place_categories']),
      eventCategories: stringList(json['event_categories']),
    );
  }
}
