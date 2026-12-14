import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../config.dart';
import '../main.dart';
import '../models/spot.dart';
import '../widgets/type_filter_bar.dart';

/// Form to add the user's own spot. Tap the small map to place the pin.
class AddSpotScreen extends StatefulWidget {
  const AddSpotScreen({super.key, this.initialLocation});
  final LatLng? initialLocation;

  @override
  State<AddSpotScreen> createState() => _AddSpotScreenState();
}

class _AddSpotScreenState extends State<AddSpotScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _area = TextEditingController();
  final _bestTime = TextEditingController();
  final _notes = TextEditingController();
  final Set<ShootType> _types = {};
  late LatLng _point = widget.initialLocation ?? AppConfig.dallas;

  @override
  void dispose() {
    _name.dispose();
    _area.dispose();
    _bestTime.dispose();
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add a spot')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Tap the map to place the pin',
                style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                height: 220,
                child: FlutterMap(
                  options: MapOptions(
                    initialCenter: _point,
                    initialZoom: 13,
                    onTap: (tapPosition, p) => setState(() => _point = p),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: AppConfig.tileUrl,
                      userAgentPackageName: AppConfig.userAgentPackage,
                    ),
                    MarkerLayer(markers: [
                      Marker(
                        point: _point,
                        width: 40,
                        height: 40,
                        child: const Icon(Icons.push_pin,
                            size: 34, color: Colors.redAccent),
                      ),
                    ]),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${_point.latitude.toStringAsFixed(5)}, '
              '${_point.longitude.toStringAsFixed(5)}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(
                  labelText: 'Name *', border: OutlineInputBorder()),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Give it a name' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _area,
              decoration: const InputDecoration(
                  labelText: 'Area or neighborhood',
                  border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            Text('Good for', style: Theme.of(context).textTheme.titleSmall),
            TypeFilterBar(
              selected: _types,
              onChanged: (s) => setState(() {
                _types
                  ..clear()
                  ..addAll(s);
              }),
            ),
            TextFormField(
              controller: _bestTime,
              decoration: const InputDecoration(
                  labelText: 'Best time (e.g. sunset, facing east)',
                  border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _notes,
              maxLines: 4,
              decoration: const InputDecoration(
                  labelText: 'Notes: angles, parking, gear, rules',
                  border: OutlineInputBorder()),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.check),
              label: const Text('Save spot'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final region = regionFor(_point.latitude, _point.longitude);
    final fortWorth = region == 'Fort Worth';
    final store = StoreScope.of(context);
    final spot = Spot(
      region: region,
      city: store.cityNear(_point),
      id: 'user-${DateTime.now().millisecondsSinceEpoch}',
      name: _name.text.trim(),
      area: _area.text.trim(),
      location: _point,
      types: {..._types},
      bestTime: _bestTime.text.trim(),
      tips: const [],
      parking: '',
      access: 'Your own spot',
      permit: fortWorth
          ? const PermitInfo(
              personal: 'Check who owns this place before you shoot.',
              commercial:
                  'Fort Worth parks need a permit for paid shoots and staged portraits.',
              url: AppConfig.fortWorthParkPermitUrl,
            )
          : region != 'Dallas'
          ? const PermitInfo(
              personal: 'Check who owns this place before you shoot.',
              commercial:
                  'Most DFW cities need a permit for paid shoots in city parks. Check with the city.',
            )
          : const PermitInfo(
              personal: 'Check who owns this place before you shoot.',
              commercial:
                  'City of Dallas property needs a permit for commercial shoots and B-roll.',
              url: AppConfig.dallasFilmPermitUrl,
            ),
      drone: const DroneInfo(
        status: DroneStatus.unknown,
        note: 'Most of Dallas is controlled airspace. Check B4UFLY or a LAANC '
            'app for this exact spot before flying.',
      ),
      userAdded: true,
      notes: _notes.text.trim(),
    );
    await store.addUserSpot(spot);
    if (mounted) Navigator.of(context).pop();
  }
}
