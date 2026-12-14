import 'package:flutter/material.dart';

import '../models/spot.dart';
import 'type_filter_bar.dart' show iconFor;

/// What the user has filtered on. Empty = show everything.
class SpotFilter {
  const SpotFilter({
    this.types = const {},
    this.views = const {},
    this.parksOnly = false,
  });

  /// Shoot types: a spot matches if it has ANY of them.
  final Set<ShootType> types;

  /// Views: a spot must have ALL of them ("sunset" + "lake" = both).
  final Set<ViewFeature> views;

  final bool parksOnly;

  bool get isEmpty => types.isEmpty && views.isEmpty && !parksOnly;

  bool matches(Spot s) =>
      (!parksOnly || s.park) &&
      (types.isEmpty || s.types.any(types.contains)) &&
      s.features.containsAll(views);

  SpotFilter copyWith({
    Set<ShootType>? types,
    Set<ViewFeature>? views,
    bool? parksOnly,
  }) =>
      SpotFilter(
        types: types ?? this.types,
        views: views ?? this.views,
        parksOnly: parksOnly ?? this.parksOnly,
      );
}

IconData viewIcon(ViewFeature f) => switch (f) {
      ViewFeature.skylineView => Icons.apartment,
      ViewFeature.sunrise => Icons.wb_twilight,
      ViewFeature.sunset => Icons.wb_sunny_outlined,
      ViewFeature.water => Icons.water,
      ViewFeature.flowers => Icons.local_florist_outlined,
    };

/// One scrolling row: Parks · shoot types · views · Clear.
class SpotFilterBar extends StatelessWidget {
  const SpotFilterBar({
    super.key,
    required this.filter,
    required this.onChanged,
  });

  final SpotFilter filter;
  final ValueChanged<SpotFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    Widget chip({
      required String label,
      required IconData icon,
      required bool selected,
      required ValueChanged<bool> onSelected,
      bool accent = false,
    }) =>
        Padding(
          padding: const EdgeInsets.only(right: 6),
          child: FilterChip(
            label: Text(label),
            avatar: Icon(icon, size: 18),
            selected: selected,
            selectedColor: accent ? scheme.tertiaryContainer : null,
            onSelected: onSelected,
          ),
        );

    Widget divider() => Container(
          width: 1,
          height: 24,
          margin: const EdgeInsets.only(right: 6, left: 2),
          color: scheme.outlineVariant,
        );

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          chip(
            label: 'Parks & gardens',
            icon: Icons.park_outlined,
            selected: filter.parksOnly,
            accent: true,
            onSelected: (on) => onChanged(filter.copyWith(parksOnly: on)),
          ),
          divider(),
          for (final v in ViewFeature.values)
            chip(
              label: v.label,
              icon: viewIcon(v),
              selected: filter.views.contains(v),
              accent: true,
              onSelected: (on) {
                final next = {...filter.views};
                on ? next.add(v) : next.remove(v);
                onChanged(filter.copyWith(views: next));
              },
            ),
          divider(),
          for (final t in ShootType.values)
            chip(
              label: t.label,
              icon: iconFor(t),
              selected: filter.types.contains(t),
              onSelected: (on) {
                final next = {...filter.types};
                on ? next.add(t) : next.remove(t);
                onChanged(filter.copyWith(types: next));
              },
            ),
          if (!filter.isEmpty)
            TextButton.icon(
              onPressed: () => onChanged(const SpotFilter()),
              icon: const Icon(Icons.clear, size: 18),
              label: const Text('Clear'),
            ),
        ],
      ),
    );
  }
}
