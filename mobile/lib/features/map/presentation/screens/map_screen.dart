// ignore_for_file: unused_element

import 'dart:async';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import '../../../common/presentation/widgets/app_back_button.dart';
import '../../data/places_repository.dart';
import '../../domain/map_event.dart';
import '../../domain/place.dart';
import '../../domain/place_product.dart';
import '../controllers/map_controller.dart';

class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  final _defaultPosition = const LatLng(7.119349, -73.122741); // Bucaramanga
  GoogleMapController? _mapController;
  BitmapDescriptor? _appMarkerIcon;
  Place? _selectedPlace;
  bool _loadingLocation = false;
  bool _loadingProducts = false;
  List<PlaceProduct> _selectedProducts = const [];
  final Map<String, BitmapDescriptor> _markerCache = {};

  @override
  Widget build(BuildContext context) {
    final mapState = ref.watch(mapControllerProvider);

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: const Text('UIS Map'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.read(mapControllerProvider.notifier).refresh(),
          ),
        ],
      ),
      body: mapState.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error:
            (error, _) => Center(child: Text('Error cargando el mapa: $error')),
        data: (state) {
          final markers = _buildMarkers(state.places, state.events);
          return Stack(
            children: [
              Positioned.fill(
                child: GoogleMap(
                  initialCameraPosition: CameraPosition(
                    target:
                        state.places.isNotEmpty
                            ? _placeLatLng(state.places.first) ??
                                _defaultPosition
                            : _defaultPosition,
                    zoom: 15,
                  ),
                  myLocationEnabled: true,
                  myLocationButtonEnabled: false,
                  zoomControlsEnabled: false,
                  markers: markers,
                  onMapCreated: (controller) => _mapController = controller,
                  onTap: (_) => setState(() => _selectedPlace = null),
                ),
              ),
              Positioned(left: 16, right: 16, top: 16, child: _SearchBar()),
              Positioned(
                left: 0,
                right: 0,
                top: 76,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      _FilterChips(
                        title: 'Categorías',
                        items: state.catalog.placeCategories,
                        selected: state.selectedCategory,
                        onSelected:
                            (value) => ref
                                .read(mapControllerProvider.notifier)
                                .filterByCategory(value),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                right: 16,
                bottom: 180,
                child: Column(
                  children: [
                    _CircleButton(
                      icon: Icons.my_location,
                      onTap: _centerOnUser,
                      loading: _loadingLocation,
                    ),
                    const SizedBox(height: 12),
                    if (_selectedPlace != null)
                      _CircleButton(
                        icon: Icons.directions,
                        onTap: () => _openDirections(_selectedPlace!),
                      ),
                  ],
                ),
              ),
              if (_selectedPlace != null)
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 12,
                  child: _PlaceGlassCard(
                    place: _selectedPlace!,
                    onDirections: () => _openDirections(_selectedPlace!),
                    onStart: () => _openDirections(_selectedPlace!),
                    products: _selectedProducts,
                    loadingProducts: _loadingProducts,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  void _moveCameraTo(Place place) {
    final target = _placeLatLng(place);
    if (target != null) {
      unawaited(_mapController?.animateCamera(CameraUpdate.newLatLng(target)));
    }
  }

  LatLng? _placeLatLng(Place place) {
    final location = place.location;
    final lat = location?['lat'] ?? location?['latitude'];
    final lng = location?['lng'] ?? location?['longitude'];
    if (lat is num && lng is num) {
      return LatLng(lat.toDouble(), lng.toDouble());
    }
    return null;
  }

  Set<Marker> _buildMarkers(List<Place> places, List<MapEvent> events) {
    final markers = <Marker>{};
    for (final place in places) {
      final pos = _placeLatLng(place);
      if (pos == null) continue;
      final markerIcon =
          _markerCache[place.id] ??
          _appMarkerIcon ??
          BitmapDescriptor.defaultMarkerWithHue(
            place.kind == 'spot'
                ? BitmapDescriptor.hueViolet
                : BitmapDescriptor.hueGreen,
          );
      if (!_markerCache.containsKey(place.id)) {
        _loadMarkerForPlace(place);
      }
      markers.add(
        Marker(
          markerId: MarkerId('place-${place.id}'),
          position: pos,
          icon: markerIcon,
          anchor: const Offset(0.5, 0.5),
          onTap: () {
            setState(() {
              _selectedPlace = place;
              _selectedProducts = const [];
            });
            _loadProducts(place);
            _moveCameraTo(place);
          },
        ),
      );
    }
    for (final event in events) {
      final pos = _latLngFromAny(event.location);
      if (pos == null) continue;
      markers.add(
        Marker(
          markerId: MarkerId('event-${event.id}'),
          position: pos,
          icon:
              _appMarkerIcon ??
              BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
          onTap: () {},
        ),
      );
    }
    return markers;
  }

  @override
  void initState() {
    super.initState();
    _loadMarkerIcon();
  }

  Future<void> _loadMarkerIcon() async {
    final bytes = await _circleBytesFromAsset(
      'assets/images/talk_go_avatar.png',
    );
    if (bytes == null) return;
    final icon = BitmapDescriptor.fromBytes(bytes);
    setState(() => _appMarkerIcon = icon);
  }

  Future<void> _centerOnUser() async {
    setState(() => _loadingLocation = true);
    try {
      // TODO: integrar geolocator para obtener posición real
      await _mapController?.animateCamera(
        CameraUpdate.newLatLng(_defaultPosition),
      );
    } finally {
      if (mounted) setState(() => _loadingLocation = false);
    }
  }

  Future<void> _openDirections(Place place) async {
    final target = _placeLatLng(place);
    if (target == null) return;
    final key = dotenv.env['GOOGLE_MAPS_DIRECTIONS_KEY'];
    if (key != null && key.isNotEmpty) {
      // TODO: integrar llamada a Google Directions API con la key y dibujar polilínea.
      // Por ahora, abrimos fallback en Maps.
    }
    final fallback =
        'https://www.google.com/maps/dir/?api=1&destination=${target.latitude},${target.longitude}';
    final uri = Uri.parse(fallback);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _loadMarkerForPlace(Place place) async {
    final url = place.thumbnailUrl ?? place.heroImageUrl;
    if (url == null || url.isEmpty) {
      // fallback al logo de la app
      final fallback = await _circleBytesFromAsset(
        'assets/images/talk_go_avatar.png',
      );
      if (fallback == null) return;
      final icon = BitmapDescriptor.fromBytes(fallback);
      if (!mounted) return;
      setState(() => _markerCache[place.id] = icon);
      return;
    }
    try {
      final bytes = await _circleBytesFromUrl(url, targetWidth: 120);
      if (bytes == null) return;
      final icon = BitmapDescriptor.fromBytes(bytes);
      if (!mounted) return;
      setState(() {
        _markerCache[place.id] = icon;
      });
    } catch (_) {
      // ignore: avoid_print
      print('No se pudo cargar icono de marcador para ${place.id}');
    }
  }

  Future<Uint8List?> _circleBytesFromUrl(
    String url, {
    int targetWidth = 96,
  }) async {
    final byteData = await NetworkAssetBundle(Uri.parse(url)).load(url);
    return _circleBytes(byteData.buffer.asUint8List(), targetWidth);
  }

  Future<Uint8List?> _circleBytesFromAsset(
    String asset, {
    int targetWidth = 96,
  }) async {
    final byteData = await rootBundle.load(asset);
    return _circleBytes(byteData.buffer.asUint8List(), targetWidth);
  }

  Future<Uint8List?> _circleBytes(Uint8List data, int size) async {
    final codec = await instantiateImageCodec(
      data,
      targetWidth: size,
      targetHeight: size,
    );
    final frame = await codec.getNextFrame();
    final img = frame.image;
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder);
    final paint = Paint()..isAntiAlias = true;
    final rect = Rect.fromLTWH(0, 0, size.toDouble(), size.toDouble());
    canvas.clipPath(Path()..addOval(rect));
    // Invertir verticalmente para evitar espejo en Google Maps.
    canvas.translate(0, size.toDouble());
    canvas.scale(1, -1);
    canvas.drawImageRect(
      img,
      Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
      rect,
      paint,
    );
    final picture = recorder.endRecording();
    final pngImage = await picture.toImage(size, size);
    final byteData = await pngImage.toByteData(format: ImageByteFormat.png);
    return byteData?.buffer.asUint8List();
  }

  Future<void> _loadProducts(Place place) async {
    setState(() {
      _loadingProducts = true;
      _selectedProducts = const [];
    });
    try {
      final repo = ref.read(placesRepositoryProvider);
      final products = await repo.fetchProducts(place.id);
      if (!mounted) return;
      setState(() => _selectedProducts = products);
    } catch (_) {
      // ignore: avoid_print
      print('No se pudieron cargar productos de ${place.id}');
    } finally {
      if (mounted) setState(() => _loadingProducts = false);
    }
  }

  LatLng? _latLngFromAny(Map<String, dynamic>? map) {
    final lat = map?['lat'] ?? map?['latitude'];
    final lng = map?['lng'] ?? map?['longitude'];
    if (lat is num && lng is num) {
      return LatLng(lat.toDouble(), lng.toDouble());
    }
    return null;
  }
}

class _MapHero extends StatelessWidget {
  const _MapHero({
    required this.places,
    required this.events,
    required this.defaultPosition,
    required this.onMapCreated,
    required this.onPlaceSelected,
    required this.onEventSelected,
  });

  final List<Place> places;
  final List<MapEvent> events;
  final LatLng defaultPosition;
  final void Function(GoogleMapController controller) onMapCreated;
  final ValueChanged<Place> onPlaceSelected;
  final ValueChanged<MapEvent> onEventSelected;

  @override
  Widget build(BuildContext context) {
    final markers = <Marker>{};
    for (final place in places) {
      final position = _latLngFromMap(place.location);
      if (position == null) continue;
      final markerHue =
          place.kind == 'spot'
              ? BitmapDescriptor.hueViolet
              : BitmapDescriptor.hueRed;
      markers.add(
        Marker(
          markerId: MarkerId('place-${place.id}'),
          position: position,
          icon: BitmapDescriptor.defaultMarkerWithHue(markerHue),
          infoWindow: InfoWindow(
            title: place.name,
            snippet: place.category,
            onTap: () => onPlaceSelected(place),
          ),
          onTap: () => onPlaceSelected(place),
        ),
      );
    }
    for (final event in events) {
      LatLng? position = _latLngFromMap(event.location);
      if (position == null && event.placeId != null) {
        final host = _placeById(event.placeId);
        position = _latLngFromMap(host?.location);
      }
      if (position == null) continue;
      markers.add(
        Marker(
          markerId: MarkerId('event-${event.id}'),
          position: position,
          icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueAzure,
          ),
          infoWindow: InfoWindow(
            title: '[Evento] ${event.title}',
            snippet: event.category,
            onTap: () => onEventSelected(event),
          ),
          onTap: () => onEventSelected(event),
        ),
      );
    }

    final initialCamera =
        places.isNotEmpty
            ? CameraPosition(
              target: _latLngFromMap(places.first.location) ?? defaultPosition,
              zoom: 15,
            )
            : CameraPosition(target: defaultPosition, zoom: 15);

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: SizedBox(
        height: 320,
        child: Stack(
          children: [
            GoogleMap(
              initialCameraPosition: initialCamera,
              myLocationButtonEnabled: false,
              zoomControlsEnabled: false,
              markers: markers,
              onMapCreated: onMapCreated,
            ),
            Positioned(top: 16, left: 16, right: 16, child: _SearchBar()),
          ],
        ),
      ),
    );
  }

  LatLng? _latLngFromMap(Map<String, dynamic>? data) {
    final lat = data?['lat'] ?? data?['latitude'];
    final lng = data?['lng'] ?? data?['longitude'];
    if (lat is num && lng is num) {
      return LatLng(lat.toDouble(), lng.toDouble());
    }
    return null;
  }

  Place? _placeById(String? id) {
    if (id == null) return null;
    try {
      return places.firstWhere((place) => place.id == id);
    } catch (_) {
      return null;
    }
  }
}

class _SearchBar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 4,
      borderRadius: BorderRadius.circular(24),
      child: TextField(
        readOnly: true,
        decoration: InputDecoration(
          hintText: 'Buscar en mapas',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: const Icon(Icons.mic),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(24),
            borderSide: BorderSide.none,
          ),
          filled: true,
        ),
        onTap: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('La búsqueda inteligente llegará pronto.'),
            ),
          );
        },
      ),
    );
  }
}

class _FilterChips extends StatelessWidget {
  const _FilterChips({
    required this.title,
    required this.items,
    required this.onSelected,
    this.selected,
  });

  final String title;
  final List<String> items;
  final ValueChanged<String?> onSelected;
  final String? selected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              ChoiceChip(
                label: const Text('Todos'),
                selected: selected == null,
                onSelected: (_) => onSelected(null),
              ),
              const SizedBox(width: 8),
              ...items.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(item),
                    selected: selected == item,
                    onSelected: (_) => onSelected(item),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _GuideSection extends StatelessWidget {
  const _GuideSection({required this.places});

  final List<Place> places;

  @override
  Widget build(BuildContext context) {
    if (places.isEmpty) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Guías que nos encantan',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 140,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: places.length.clamp(0, 6),
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, index) {
              final place = places[index];
              return AspectRatio(
                aspectRatio: 1,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (place.heroImageUrl != null)
                        Image.network(place.heroImageUrl!, fit: BoxFit.cover)
                      else
                        Container(color: Colors.grey.shade200),
                      Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [Colors.black87, Colors.transparent],
                          ),
                        ),
                      ),
                      Positioned(
                        left: 12,
                        right: 12,
                        bottom: 12,
                        child: Text(
                          place.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _EventsSection extends StatelessWidget {
  const _EventsSection({required this.events, required this.onTap});

  final List<MapEvent> events;
  final ValueChanged<MapEvent> onTap;

  @override
  Widget build(BuildContext context) {
    if (events.isEmpty) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Eventos destacados',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        ...events.map(
          (event) => Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              leading:
                  event.bannerUrl != null
                      ? CircleAvatar(
                        backgroundImage: NetworkImage(event.bannerUrl!),
                      )
                      : const CircleAvatar(child: Icon(Icons.event)),
              title: Text(event.title),
              subtitle: Text(
                '${event.category} · ${_formatRange(event.startAt, event.endAt)}',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => onTap(event),
            ),
          ),
        ),
      ],
    );
  }

  String _formatRange(DateTime start, DateTime end) {
    final startStr =
        '${start.day}/${start.month} ${start.hour.toString().padLeft(2, '0')}:${start.minute.toString().padLeft(2, '0')}';
    final endStr =
        '${end.day}/${end.month} ${end.hour.toString().padLeft(2, '0')}:${end.minute.toString().padLeft(2, '0')}';
    return '$startStr · $endStr';
  }
}

class _PlacesList extends StatelessWidget {
  const _PlacesList({
    required this.title,
    required this.places,
    required this.onSelect,
  });

  final String title;
  final List<Place> places;
  final ValueChanged<Place> onSelect;

  @override
  Widget build(BuildContext context) {
    if (places.isEmpty) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        ...places.map(
          (place) => Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              leading: CircleAvatar(
                backgroundImage:
                    place.thumbnailUrl != null
                        ? NetworkImage(place.thumbnailUrl!)
                        : null,
                child:
                    place.thumbnailUrl == null
                        ? const Icon(Icons.storefront)
                        : null,
              ),
              title: Text(place.name),
              subtitle: Text(place.description ?? place.category),
              trailing: const Icon(Icons.launch),
              onTap: () => onSelect(place),
            ),
          ),
        ),
      ],
    );
  }
}

class _PlaceDetailSheet extends ConsumerStatefulWidget {
  const _PlaceDetailSheet({required this.place});

  final Place place;

  @override
  ConsumerState<_PlaceDetailSheet> createState() => _PlaceDetailSheetState();
}

class _PlaceDetailSheetState extends ConsumerState<_PlaceDetailSheet> {
  late Future<List<PlaceProduct>> _productsFuture;

  @override
  void initState() {
    super.initState();
    _productsFuture = ref
        .read(placesRepositoryProvider)
        .fetchProducts(widget.place.id);
  }

  @override
  Widget build(BuildContext context) {
    final place = widget.place;
    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      expand: false,
      builder:
          (_, controller) => Padding(
            padding: const EdgeInsets.all(16),
            child: ListView(
              controller: controller,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade400,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    radius: 28,
                    backgroundImage:
                        place.thumbnailUrl != null
                            ? NetworkImage(place.thumbnailUrl!)
                            : null,
                    child:
                        place.thumbnailUrl == null
                            ? const Icon(Icons.store)
                            : null,
                  ),
                  title: Text(
                    place.name,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  subtitle: Text(place.category),
                  trailing:
                      place.isVerified
                          ? const Icon(Icons.verified, color: Colors.green)
                          : null,
                ),
                if (place.description != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(place.description!),
                  ),
                const SizedBox(height: 16),
                _ContactChips(contact: place.contact),
                const SizedBox(height: 16),
                Text(
                  'Productos',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                FutureBuilder<List<PlaceProduct>>(
                  future: _productsFuture,
                  builder: (_, snapshot) {
                    if (!snapshot.hasData) {
                      if (snapshot.hasError) {
                        return Text(
                          'Error cargando productos: ${snapshot.error}',
                        );
                      }
                      return const Center(child: CircularProgressIndicator());
                    }
                    final products = snapshot.data!;
                    if (products.isEmpty) {
                      return const Text(
                        'Este marketplace aún no registra productos.',
                      );
                    }
                    return Column(
                      children:
                          products
                              .map(
                                (product) => ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  leading:
                                      product.imageUrl != null
                                          ? ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            child: Image.network(
                                              product.imageUrl!,
                                              width: 48,
                                              height: 48,
                                              fit: BoxFit.cover,
                                            ),
                                          )
                                          : const Icon(Icons.shopping_bag),
                                  title: Text(product.name),
                                  subtitle: Text(
                                    product.description ?? 'Producto destacado',
                                  ),
                                  trailing: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      if (product.price != null)
                                        Text(
                                          '\$${product.price!.toStringAsFixed(0)}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      if (product.ctaUrl != null)
                                        TextButton(
                                          onPressed:
                                              () => _launchUrl(product.ctaUrl!),
                                          child: const Text('Contactar'),
                                        ),
                                    ],
                                  ),
                                ),
                              )
                              .toList(),
                    );
                  },
                ),
              ],
            ),
          ),
    );
  }

  Future<void> _launchUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo abrir el enlace')),
        );
      }
    }
  }
}

class _ContactChips extends StatelessWidget {
  const _ContactChips({this.contact});

  final Map<String, dynamic>? contact;

  @override
  Widget build(BuildContext context) {
    final items = <Widget>[];
    if (contact == null) return const SizedBox.shrink();
    void addChip(String label, String value, String scheme) {
      items.add(
        ActionChip(
          label: Text(label),
          onPressed: () => launchUrl(Uri.parse('$scheme$value')),
        ),
      );
    }

    final phone = contact?['phone']?.toString();
    final whatsapp = contact?['whatsapp']?.toString();
    final instagram = contact?['instagram']?.toString();
    final email = contact?['email']?.toString();

    if (phone != null && phone.isNotEmpty) addChip('Llamar', phone, 'tel:');
    if (whatsapp != null && whatsapp.isNotEmpty) {
      addChip('WhatsApp', whatsapp, 'https://wa.me/');
    }
    if (instagram != null && instagram.isNotEmpty) {
      addChip('Instagram', instagram, 'https://instagram.com/');
    }
    if (email != null && email.isNotEmpty) addChip('Correo', email, 'mailto:');

    if (items.isEmpty) return const SizedBox.shrink();

    return Wrap(spacing: 8, children: items);
  }
}

class _CircleButton extends StatelessWidget {
  const _CircleButton({
    required this.icon,
    required this.onTap,
    this.loading = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: loading ? null : onTap,
      child: Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child:
            loading
                ? const Padding(
                  padding: EdgeInsets.all(10),
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
                : Icon(icon, color: const Color(0xFF0F6D3A)),
      ),
    );
  }
}

class _PlaceGlassCard extends StatelessWidget {
  const _PlaceGlassCard({
    required this.place,
    required this.onDirections,
    required this.onStart,
    required this.products,
    required this.loadingProducts,
  });

  final Place place;
  final VoidCallback onDirections;
  final VoidCallback onStart;
  final List<PlaceProduct> products;
  final bool loadingProducts;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.9),
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (place.heroImageUrl != null && place.heroImageUrl!.isNotEmpty)
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: AspectRatio(
                    aspectRatio: 16 / 9,
                    child: Image.network(
                      place.heroImageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder:
                          (_, __, ___) =>
                              Container(color: Colors.grey.shade200),
                    ),
                  ),
                ),
              if (place.heroImageUrl != null && place.heroImageUrl!.isNotEmpty)
                const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          place.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          place.description ?? '',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.black54),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          place.category,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF0F6D3A),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.bookmark_border, color: Colors.black54),
                ],
              ),
              const SizedBox(height: 12),
              if (loadingProducts)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: LinearProgressIndicator(minHeight: 4),
                ),
              if (!loadingProducts && products.isNotEmpty)
                SizedBox(
                  height: 100,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: products.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final product = products[index];
                      return ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: AspectRatio(
                          aspectRatio: 1.4,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              if (product.imageUrl != null &&
                                  product.imageUrl!.isNotEmpty)
                                Image.network(
                                  product.imageUrl!,
                                  fit: BoxFit.cover,
                                  errorBuilder:
                                      (_, __, ___) => Container(
                                        color: Colors.grey.shade200,
                                      ),
                                )
                              else
                                Container(color: Colors.grey.shade200),
                              Align(
                                alignment: Alignment.bottomLeft,
                                child: Container(
                                  color: Colors.black.withOpacity(0.45),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 4,
                                  ),
                                  child: Text(
                                    product.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              if (!loadingProducts && products.isNotEmpty)
                const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: onDirections,
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Color(0xFF0F6D3A)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Cómo llegar',
                        style: TextStyle(color: Color(0xFF0F6D3A)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: onStart,
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF0F6D3A),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text('Iniciar'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
