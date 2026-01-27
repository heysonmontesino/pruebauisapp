import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_provider.dart';
import '../domain/map_catalog.dart';
import '../domain/map_event.dart';
import '../domain/place.dart';
import '../domain/place_product.dart';

final placesRepositoryProvider = Provider<PlacesRepository>((ref) {
  final dio = ref.watch(dioProvider);
  return PlacesRepository(dio);
});

class PlacesRepository {
  PlacesRepository(this._dio);

  final Dio _dio;

  Future<MapCatalog> fetchCatalog() async {
    final response = await _dio.get<Map<String, dynamic>>('/places/catalog');
    return MapCatalog.fromJson(response.data ?? {});
  }

  Future<List<Place>> fetchPlaces({String? category, String? kind}) async {
    final response = await _dio.get<List<dynamic>>(
      '/places',
      queryParameters: {
        if (category != null && category.isNotEmpty) 'category': category,
        if (kind != null && kind.isNotEmpty) 'kind': kind,
      },
    );
    final data = response.data ?? [];
    return data
        .map((json) => Place.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<List<MapEvent>> fetchEvents() async {
    final response = await _dio.get<List<dynamic>>('/places/events');
    final data = response.data ?? [];
    return data
        .map((json) => MapEvent.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<List<PlaceProduct>> fetchProducts(String placeId) async {
    final response = await _dio.get<List<dynamic>>('/places/$placeId/products');
    final data = response.data ?? [];
    return data
        .map((json) => PlaceProduct.fromJson(json as Map<String, dynamic>))
        .toList();
  }
}
