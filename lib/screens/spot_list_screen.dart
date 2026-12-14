import 'package:flutter/material.dart';

import '../main.dart';
import '../models/spot.dart';
import '../widgets/spot_filter_bar.dart';
import '../widgets/type_filter_bar.dart';
import 'spot_detail_screen.dart';

class SpotListScreen extends StatefulWidget {
  const SpotListScreen({
    super.key,
    required this.spots,
    required this.emptyText,
  });

  final List<Spot> spots;
  final String emptyText;

  @override
  State<SpotListScreen> createState() => _SpotListScreenState();
}

class _SpotListScreenState extends State<SpotListScreen> {
  SpotFilter _filter = const SpotFilter();
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final q = _query.toLowerCase();
    final spots = widget.spots
        .where((s) => _filter.matches(s))
        .where((s) =>
            q.isEmpty ||
            s.name.toLowerCase().contains(q) ||
            s.area.toLowerCase().contains(q))
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: TextField(
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Search by name or area',
              border: OutlineInputBorder(),
              isDense: true,
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        SpotFilterBar(
          filter: _filter,
          onChanged: (f) => setState(() => _filter = f),
        ),
        Expanded(
          child: spots.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(widget.emptyText, textAlign: TextAlign.center),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.only(bottom: 96),
                  itemCount: spots.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final s = spots[i];
                    final fav = store.isFavorite(s.id);
                    return ListTile(
                      leading: CircleAvatar(
                        child: Icon(s.userAdded
                            ? Icons.push_pin
                            : s.park
                            ? Icons.park
                            : (s.types.isEmpty
                                ? Icons.camera_alt
                                : iconFor(s.types.first))),
                      ),
                      title: Text(s.name),
                      subtitle: Text(
                        [
                          s.area,
                          [
                            ...s.features.map((f) => f.label),
                            if (s.features.isEmpty)
                              ...s.types.map((t) => t.label),
                          ].join(' · ')
                        ]
                            .where((x) => x.isNotEmpty)
                            .join('\n'),
                      ),
                      isThreeLine: s.area.isNotEmpty &&
                          (s.types.isNotEmpty || s.features.isNotEmpty),
                      trailing: IconButton(
                        tooltip: fav ? 'Remove from saved' : 'Save',
                        icon: Icon(fav ? Icons.favorite : Icons.favorite_border,
                            color: fav ? Colors.redAccent : null),
                        onPressed: () => store.toggleFavorite(s.id),
                      ),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => SpotDetailScreen(spotId: s.id),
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
