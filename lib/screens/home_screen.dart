import 'package:flutter/material.dart';

import '../config.dart';
import '../main.dart';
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
          SpotListScreen(spots: store.all, emptyText: 'No spots yet.'),
          SpotListScreen(
            spots: store.favorites,
            emptyText:
                'Tap the heart on a spot to save it here.\nSpots you add also show up here.',
          ),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConfig.appName),
        actions: [
          IconButton(
            tooltip: 'About and rules',
            icon: const Icon(Icons.info_outline),
            onPressed: () => _showAbout(context),
          ),
        ],
      ),
      body: body,
      floatingActionButton: FloatingActionButton.extended(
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
