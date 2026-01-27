import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/places_repository.dart';
import '../../domain/map_catalog.dart';
import '../../domain/map_event.dart';
import '../../domain/place.dart';

final mapControllerProvider = AsyncNotifierProvider<MapController, MapState>(
  MapController.new,
);

class MapState {
  const MapState({
    required this.catalog,
    required this.places,
    required this.events,
    this.selectedCategory,
    this.selectedKind,
  });

  final MapCatalog catalog;
  final List<Place> places;
  final List<MapEvent> events;
  final String? selectedCategory;
  final String? selectedKind;

  MapState copyWith({
    MapCatalog? catalog,
    List<Place>? places,
    List<MapEvent>? events,
    String? selectedCategory,
    String? selectedKind,
  }) {
    return MapState(
      catalog: catalog ?? this.catalog,
      places: places ?? this.places,
      events: events ?? this.events,
      selectedCategory: selectedCategory ?? this.selectedCategory,
      selectedKind: selectedKind ?? this.selectedKind,
    );
  }
}

class MapController extends AsyncNotifier<MapState> {
  late final PlacesRepository _repository;

  @override
  Future<MapState> build() async {
    _repository = ref.watch(placesRepositoryProvider);
    final catalog = await _repository.fetchCatalog();
    final places = await _repository.fetchPlaces();
    final events = await _repository.fetchEvents();
    return MapState(catalog: catalog, places: places, events: events);
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(build);
  }

  Future<void> filterByCategory(String? category) async {
    final current = state.value;
    if (current == null) return;
    state = const AsyncValue.loading();
    try {
      final places = await _repository.fetchPlaces(
        category: category,
        kind: current.selectedKind,
      );
      state = AsyncValue.data(
        current.copyWith(places: places, selectedCategory: category),
      );
    } catch (error, stack) {
      state = AsyncError(error, stack);
    }
  }

  Future<void> filterByKind(String? kind) async {
    final current = state.value;
    if (current == null) return;
    state = const AsyncValue.loading();
    try {
      final places = await _repository.fetchPlaces(
        category: current.selectedCategory,
        kind: kind,
      );
      state = AsyncValue.data(
        current.copyWith(places: places, selectedKind: kind),
      );
    } catch (error, stack) {
      state = AsyncError(error, stack);
    }
  }

  Future<void> reloadEvents() async {
    final current = state.value;
    if (current == null) return;
    try {
      final events = await _repository.fetchEvents();
      state = AsyncValue.data(current.copyWith(events: events));
    } catch (error, stack) {
      state = AsyncError(error, stack);
    }
  }
}
