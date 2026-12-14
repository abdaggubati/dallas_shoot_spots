import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import '../config.dart';
import '../main.dart';
import '../services/spot_store.dart';
import '../models/spot.dart';
import '../widgets/photo_carousel.dart';
import '../widgets/spot_filter_bar.dart';
import 'add_spot_screen.dart';
import 'spot_detail_screen.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final _map = MapController();
  SpotFilter _filter = const SpotFilter();
  String? _shownCity;

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final spots =
        store.visible.where((s) => _filter.matches(s)).toList();

    // Zoom the map to the chosen city (or back out to all of DFW).
    final city = store.city;
    if (_shownCity != null && _shownCity != city) {
      final points = store.visible.map((s) => s.location).toList();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (city == SpotStore.allAreas || points.isEmpty) {
          _map.move(AppConfig.allDfw.center, AppConfig.allDfw.zoom);
        } else if (points.length == 1) {
          _map.move(points.first, 14);
        } else {
          _map.fitCamera(CameraFit.bounds(
            bounds: LatLngBounds.fromPoints(points),
            padding: const EdgeInsets.all(48),
            maxZoom: 14,
          ));
        }
      });
    }
    _shownCity = city;
    final scheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        SpotFilterBar(
          filter: _filter,
          onChanged: (f) => setState(() => _filter = f),
        ),
        Expanded(
          child: FlutterMap(
            mapController: _map,
            options: MapOptions(
              initialCenter: AppConfig.allDfw.center,
              initialZoom: AppConfig.allDfw.zoom,
              onLongPress: (tapPosition, point) => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => AddSpotScreen(initialLocation: point),
                ),
              ),
            ),
            children: [
              TileLayer(
                urlTemplate: AppConfig.tileUrl,
                userAgentPackageName: AppConfig.userAgentPackage,
              ),
              MarkerLayer(
                markers: [
                  for (final s in spots)
                    Marker(
                      point: s.location,
                      width: 44,
                      height: 44,
                      child: GestureDetector(
                        onTap: () => _preview(context, s),
                        child: Icon(
                          s.userAdded
                              ? Icons.push_pin
                              : (s.park ? Icons.park : Icons.camera_alt),
                          size: 34,
                          color: store.isFavorite(s.id)
                              ? Colors.redAccent
                              : scheme.primary,
                          shadows: const [
                            Shadow(blurRadius: 4, color: Colors.black54),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              RichAttributionWidget(
                attributions: [TextSourceAttribution(AppConfig.tileAttribution)],
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(6),
          child: Text(
            'Tip: press and hold the map to add your own spot',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    );
  }

  void _preview(BuildContext context, Spot s) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      // Lets the sheet scroll instead of overflowing on short phone screens.
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PhotoCarousel(spot: s, height: 160),
            const SizedBox(height: 10),
            Text(s.name, style: Theme.of(ctx).textTheme.titleLarge),
            Text(s.area),
            const SizedBox(height: 8),
            if (s.bestTime.isNotEmpty)
              Row(children: [
                const Icon(Icons.wb_twilight, size: 18),
                const SizedBox(width: 6),
                Expanded(child: Text(s.bestTime)),
              ]),
            const SizedBox(height: 12),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48)),
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => SpotDetailScreen(spotId: s.id),
                ));
              },
              icon: const Icon(Icons.arrow_forward),
              label: const Text('Light, weather and rules'),
            ),
          ],
        ),
      ),
    );
  }
}
