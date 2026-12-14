import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config.dart';
import '../main.dart';
import '../models/spot.dart';
import '../services/sun_times.dart';
import '../services/weather_service.dart';
import '../widgets/photo_gallery.dart';
import '../widgets/spot_filter_bar.dart' show viewIcon;
import '../widgets/type_filter_bar.dart';

class SpotDetailScreen extends StatefulWidget {
  const SpotDetailScreen({super.key, required this.spotId});
  final String spotId;

  @override
  State<SpotDetailScreen> createState() => _SpotDetailScreenState();
}

class _SpotDetailScreenState extends State<SpotDetailScreen> {
  final _weather = WeatherService();
  Future<List<HourForecast>>? _forecast;
  int _dayOffset = 0; // 0 = today … 6

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final spot = store.byId(widget.spotId);
    if (spot == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('This spot was removed.')),
      );
    }
    _forecast ??=
        _weather.hourly(spot.location.latitude, spot.location.longitude);

    final now = DateTime.now();
    final day = DateTime(now.year, now.month, now.day + _dayOffset);
    final light = SunCalculator.forDay(
        day, spot.location.latitude, spot.location.longitude);
    final fav = store.isFavorite(spot.id);

    return Scaffold(
      appBar: AppBar(
        title: Text(spot.name),
        actions: [
          IconButton(
            tooltip: fav ? 'Remove from saved' : 'Save',
            icon: Icon(fav ? Icons.favorite : Icons.favorite_border,
                color: fav ? Colors.redAccent : null),
            onPressed: () => store.toggleFavorite(spot.id),
          ),
          if (spot.userAdded)
            IconButton(
              tooltip: 'Delete my spot',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _confirmDelete(context, spot),
            ),
        ],
      ),
      // Wide screens: details on the left 70%, photo thumbnails on the
      // right 30%. Phones: a thumbnail strip on top, details below.
      body: LayoutBuilder(builder: (context, box) {
        final wide = box.maxWidth >= 800;
        final details = ListView(
        padding: EdgeInsets.fromLTRB(wide ? 16 : 12, 8, wide ? 16 : 12, 32),
        children: [
          if (!wide) ...[
            PhotoGallery(spot: spot, vertical: false),
            const SizedBox(height: 12),
          ],
          Text(spot.area, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              if (spot.park)
                const Chip(
                    avatar: Icon(Icons.park_outlined, size: 18),
                    label: Text('Park')),
              for (final f in spot.features)
                Chip(
                  avatar: Icon(viewIcon(f), size: 18),
                  label: Text(f.label),
                  backgroundColor:
                      Theme.of(context).colorScheme.tertiaryContainer,
                ),
              for (final t in spot.types)
                Chip(avatar: Icon(iconFor(t), size: 18), label: Text(t.label)),
            ],
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => _open(Uri.https('www.google.com', '/maps/dir/', {
              'api': '1',
              'destination':
                  '${spot.location.latitude},${spot.location.longitude}',
            })),
            icon: const Icon(Icons.directions),
            label: const Text('Directions'),
          ),

          // ---- Light ----
          _Section(title: 'Light', icon: Icons.wb_twilight, children: [
            _DayPicker(
              offset: _dayOffset,
              onChanged: (o) => setState(() => _dayOffset = o),
            ),
            const SizedBox(height: 8),
            _row(context, 'Morning blue hour', light.morningBlue),
            _row(context, 'Morning golden hour', light.morningGolden),
            _timeRow(context, 'Sunrise', light.sunrise),
            _timeRow(context, 'Sunset', light.sunset),
            _row(context, 'Evening golden hour', light.eveningGolden),
            _row(context, 'Evening blue hour', light.eveningBlue),
            if (spot.bestTime.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Best here: ${spot.bestTime}',
                  style: const TextStyle(fontStyle: FontStyle.italic)),
            ],
          ]),

          // ---- Weather ----
          _Section(title: 'Weather', icon: Icons.cloud_outlined, children: [
            FutureBuilder<List<HourForecast>>(
              future: _forecast,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const LinearProgressIndicator();
                }
                if (snap.hasError) {
                  return Row(children: [
                    const Expanded(child: Text('Forecast unavailable.')),
                    TextButton(
                      onPressed: () => setState(() => _forecast = null),
                      child: const Text('Retry'),
                    ),
                  ]);
                }
                final hours = snap.data!
                    .where((h) =>
                        h.time.year == day.year &&
                        h.time.month == day.month &&
                        h.time.day == day.day &&
                        h.time.hour >= 5 &&
                        h.time.hour <= 21)
                    .toList();
                if (hours.isEmpty) {
                  return const Text('No forecast for this day yet.');
                }
                return _WeatherStrip(hours: hours, light: light);
              },
            ),
            const SizedBox(height: 4),
            Text('Low cloud cover (under ~30%) means clean light; '
                '40–70% high cloud can make sunsets glow.',
                style: Theme.of(context).textTheme.bodySmall),
          ]),

          // ---- Tips ----
          if (spot.tips.isNotEmpty || spot.notes.isNotEmpty)
            _Section(title: 'Tips', icon: Icons.lightbulb_outline, children: [
              for (final t in spot.tips)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text('•  $t'),
                ),
              if (spot.notes.isNotEmpty) Text(spot.notes),
            ]),

          // ---- Getting there ----
          if (spot.parking.isNotEmpty || spot.access.isNotEmpty)
            _Section(title: 'Access', icon: Icons.local_parking, children: [
              if (spot.access.isNotEmpty) Text(spot.access),
              if (spot.parking.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text('Parking: ${spot.parking}'),
              ],
            ]),

          // ---- Permits ----
          _Section(title: 'Permits', icon: Icons.assignment_outlined, children: [
            if (spot.permit.personal.isNotEmpty)
              _labeled('Personal', spot.permit.personal),
            if (spot.permit.commercial.isNotEmpty)
              _labeled('Paid / commercial', spot.permit.commercial),
            if (spot.permit.url != null)
              TextButton.icon(
                onPressed: () => _open(Uri.parse(spot.permit.url!)),
                icon: const Icon(Icons.open_in_new),
                label: const Text('Official rules'),
              ),
          ]),

          // ---- Drones ----
          _Section(title: 'Drones', icon: Icons.flight_outlined, children: [
            _DroneBadge(status: spot.drone.status),
            const SizedBox(height: 8),
            if (spot.drone.note.isNotEmpty) Text(spot.drone.note),
            Wrap(spacing: 8, children: [
              TextButton.icon(
                onPressed: () => _open(Uri.parse(AppConfig.b4uflyUrl)),
                icon: const Icon(Icons.open_in_new),
                label: const Text('FAA B4UFLY'),
              ),
              TextButton.icon(
                onPressed: () => _open(Uri.parse(AppConfig.laancUrl)),
                icon: const Icon(Icons.open_in_new),
                label: const Text('About LAANC'),
              ),
            ]),
          ]),

          const SizedBox(height: 16),
          Text(
            'Rules change. Confirm with the property owner, the City of Dallas '
            'and the FAA before you shoot or fly. This is not legal advice.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
        );
        if (!wide) return details;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(flex: 7, child: details),
            const VerticalDivider(width: 1),
            Expanded(
              flex: 3,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: PhotoGallery(spot: spot),
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _labeled(String label, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text.rich(TextSpan(children: [
          TextSpan(
              text: '$label: ',
              style: const TextStyle(fontWeight: FontWeight.w600)),
          TextSpan(text: text),
        ])),
      );

  Widget _row(BuildContext context, String label, TimeWindow? w) {
    final value = w == null ? '—' : '${_fmt(context, w.start)} – ${_fmt(context, w.end)}';
    return _kv(label, value);
  }

  Widget _timeRow(BuildContext context, String label, DateTime? t) =>
      _kv(label, t == null ? '—' : _fmt(context, t));

  Widget _kv(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          Expanded(child: Text(k)),
          Text(v, style: const TextStyle(fontWeight: FontWeight.w600)),
        ]),
      );

  static String _fmt(BuildContext context, DateTime t) =>
      TimeOfDay.fromDateTime(t).format(context);

  Future<void> _open(Uri uri) async {
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open $uri')),
      );
    }
  }

  Future<void> _confirmDelete(BuildContext context, Spot spot) async {
    final store = StoreScope.of(context);
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this spot?'),
        content: Text('"${spot.name}" will be removed from this device.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (yes == true) {
      await store.deleteUserSpot(spot.id);
      if (context.mounted) Navigator.of(context).pop();
    }
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.icon,
    required this.children,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(top: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(icon),
              const SizedBox(width: 8),
              Text(title, style: Theme.of(context).textTheme.titleMedium),
            ]),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _DayPicker extends StatelessWidget {
  const _DayPicker({required this.offset, required this.onChanged});
  final int offset;
  final ValueChanged<int> onChanged;

  static const _names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(children: [
        for (var i = 0; i < 7; i++)
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: ChoiceChip(
              label: Text(i == 0
                  ? 'Today'
                  : _names[DateTime(now.year, now.month, now.day + i)
                          .weekday -
                      1]),
              selected: offset == i,
              onSelected: (_) => onChanged(i),
            ),
          ),
      ]),
    );
  }
}

class _WeatherStrip extends StatelessWidget {
  const _WeatherStrip({required this.hours, required this.light});
  final List<HourForecast> hours;
  final LightTimes light;

  bool _isGolden(DateTime t) {
    bool inWin(TimeWindow? w) =>
        w != null &&
        t.isAfter(w.start.subtract(const Duration(minutes: 59))) &&
        t.isBefore(w.end);
    return inWin(light.morningGolden) || inWin(light.eveningGolden);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 132,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: hours.length,
        separatorBuilder: (_, __) => const SizedBox(width: 6),
        itemBuilder: (context, i) {
          final h = hours[i];
          final golden = _isGolden(h.time);
          return Container(
            width: 74,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: golden
                  ? Colors.orange.withValues(alpha: 0.18)
                  : scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(10),
              border: golden ? Border.all(color: Colors.orange) : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(TimeOfDay.fromDateTime(h.time).format(context),
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                Text('${h.tempF.round()}°F'),
                Text('☁ ${h.cloudCover}%', style: const TextStyle(fontSize: 12)),
                Text('☔ ${h.rainChance}%', style: const TextStyle(fontSize: 12)),
                Text('${h.windMph.round()} mph',
                    style: const TextStyle(fontSize: 12)),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _DroneBadge extends StatelessWidget {
  const _DroneBadge({required this.status});
  final DroneStatus status;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      DroneStatus.authorization => Colors.amber.shade700,
      DroneStatus.permit => Colors.orange.shade800,
      DroneStatus.avoid => Colors.red.shade700,
      DroneStatus.unknown => Colors.grey.shade600,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color),
      ),
      child: Text(status.label,
          style: TextStyle(color: color, fontWeight: FontWeight.w600)),
    );
  }
}
