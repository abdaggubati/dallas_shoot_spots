import 'package:flutter/material.dart';

import '../config.dart';
import '../main.dart';
import '../services/spot_store.dart';
import 'add_spot_screen.dart';
import 'map_screen.dart';
import 'spot_list_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);

    Widget body;
    if (!store.loaded) {
      body = const Center(child: CircularProgressIndicator());
    } else if (store.error != null) {
      body = Center(child: Text(store.error!));
    } else {
      body = IndexedStack(
        index: _tab,
        children: [
          const MapScreen(),
          SpotListScreen(
              spots: store.visible, emptyText: 'No spots in this area yet.'),
          SpotListScreen(
            spots: store.favorites,
            emptyText:
                'Tap the heart on a spot to save it here.\nSpots you add also show up here.',
          ),
        ],
      );
    }

    // Phones: shorter title, compact area button, round "+" button.
    final phone = MediaQuery.sizeOf(context).width < 600;

    return Scaffold(
      appBar: AppBar(
        title: Text(phone ? 'DFW Spots' : AppConfig.appName),
        titleSpacing: phone ? 12 : null,
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Choose city',
            initialValue: store.city,
            onSelected: (c) => store.city = c,
            // Long list: keep it scrollable and not taller than the screen.
            constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.7),
            itemBuilder: (_) => [
              PopupMenuItem(
                value: SpotStore.allAreas,
                child: Text('${SpotStore.allAreas} (${store.all.length})',
                    style: const TextStyle(fontWeight: FontWeight.w600)),
              ),
              const PopupMenuDivider(),
              for (final e in store.cityCounts)
                PopupMenuItem(
                  value: e.key,
                  child: Row(children: [
                    Expanded(child: Text(e.key)),
                    Text('${e.value}',
                        style: TextStyle(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant)),
                  ]),
                ),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.place_outlined, size: 20),
                const SizedBox(width: 4),
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: phone ? 110 : 200),
                  child: Text(store.city,
                      overflow: TextOverflow.ellipsis, maxLines: 1),
                ),
                const Icon(Icons.arrow_drop_down),
              ]),
            ),
          ),
          IconButton(
            tooltip: 'About and rules',
            icon: const Icon(Icons.info_outline),
            onPressed: () => _showAbout(context),
          ),
        ],
      ),
      body: body,
      floatingActionButton: phone
          ? FloatingActionButton(
              tooltip: 'Add spot',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AddSpotScreen()),
              ),
              child: const Icon(Icons.add_location_alt_outlined),
            )
          : FloatingActionButton.extended(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AddSpotScreen()),
              ),
              icon: const Icon(Icons.add_location_alt_outlined),
              label: const Text('Add spot'),
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.map_outlined), label: 'Map'),
          NavigationDestination(icon: Icon(Icons.list), label: 'Spots'),
          NavigationDestination(
              icon: Icon(Icons.favorite_border), label: 'Saved'),
        ],
      ),
    );
  }

  void _showAbout(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: AppConfig.appName,
      applicationVersion: '0.1.0',
      children: const [
        Text(
          'Spot rules, permits and drone notes are a starting guide, not legal '
          'advice. Rules change: always confirm with the property owner, the '
          'City of Dallas and the FAA before you shoot or fly.\n\n'
          'Weather: Open-Meteo. Map: ${AppConfig.tileAttribution}.',
        ),
      ],
    );
  }
}
