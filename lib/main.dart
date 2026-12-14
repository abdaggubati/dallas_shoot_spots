import 'package:flutter/material.dart';

import 'config.dart';
import 'screens/home_screen.dart';
import 'services/spot_store.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final store = SpotStore()..load();
  runApp(ShootSpotsApp(store: store));
}

/// Makes the [SpotStore] available to every screen and rebuilds on change.
class StoreScope extends InheritedNotifier<SpotStore> {
  const StoreScope({super.key, required SpotStore store, required super.child})
      : super(notifier: store);

  static SpotStore of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<StoreScope>()!.notifier!;
}

class ShootSpotsApp extends StatelessWidget {
  const ShootSpotsApp({super.key, required this.store});
  final SpotStore store;

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFFE07A2F); // golden-hour orange
    return StoreScope(
      store: store,
      child: MaterialApp(
        title: AppConfig.appName,
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: seed),
          useMaterial3: true,
        ),
        darkTheme: ThemeData(
          colorScheme:
              ColorScheme.fromSeed(seedColor: seed, brightness: Brightness.dark),
          useMaterial3: true,
        ),
        home: const HomeScreen(),
      ),
    );
  }
}
