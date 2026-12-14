import 'package:flutter/material.dart';

import '../models/spot.dart';

/// A row of chips to filter spots by shoot type. Empty set = show all.
class TypeFilterBar extends StatelessWidget {
  const TypeFilterBar({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final Set<ShootType> selected;
  final ValueChanged<Set<ShootType>> onChanged;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          for (final t in ShootType.values)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilterChip(
                label: Text(t.label),
                avatar: Icon(iconFor(t), size: 18),
                selected: selected.contains(t),
                onSelected: (on) {
                  final next = {...selected};
                  on ? next.add(t) : next.remove(t);
                  onChanged(next);
                },
              ),
            ),
        ],
      ),
    );
  }
}

IconData iconFor(ShootType t) => switch (t) {
      ShootType.portrait => Icons.person_outline,
      ShootType.skyline => Icons.location_city,
      ShootType.urban => Icons.storefront_outlined,
      ShootType.video => Icons.videocam_outlined,
    };

bool matchesFilter(Spot s, Set<ShootType> filter) =>
    filter.isEmpty || s.types.any(filter.contains);
