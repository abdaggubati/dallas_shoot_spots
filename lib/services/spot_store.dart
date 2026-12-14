import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:latlong2/latlong.dart';

import '../models/spot.dart';

/// Holds all spots: the built-in list plus the user's own, and favorites.
class SpotStore extends ChangeNotifier {
  static const _favKey = 'favorites_v1';
  static const _userKey = 'user_spots_v1';

  List<Spot> _builtIn = [];
  List<Spot> _user = [];
  Set<String> _favorites = {};
  bool _loaded = false;
  String? _error;

  bool get loaded => _loaded;
  String? get error => _error;
  List<Spot> get all => [..._builtIn, ..._user];
  List<Spot> get userSpots => List.unmodifiable(_user);
  List<Spot> get favorites =>
      all.where((s) => _favorites.contains(s.id)).toList();

  bool isFavorite(String id) => _favorites.contains(id);

  /// Area menu value meaning "every city".
  static const allAreas = 'All DFW';

  /// Selected city (shared by the map and list tabs).
  String _city = allAreas;
  String get city => _city;
  set city(String c) {
    _city = c;
    notifyListeners();
  }

  bool inRegion(Spot s) => _city == allAreas || s.city == _city;

  /// Cities that have spots, A–Z, with how many spots each has.
  List<MapEntry<String, int>> get cityCounts {
    final counts = <String, int>{};
    for (final s in all) {
      counts[s.city] = (counts[s.city] ?? 0) + 1;
    }
    return counts.entries.toList()..sort((a, b) => a.key.compareTo(b.key));
  }

  /// City of the nearest built-in spot (for spots the user adds).
  String cityNear(LatLng p) {
    var best = 'Dallas';
    var bestDist = double.infinity;
    for (final s in _builtIn) {
      final dLat = s.location.latitude - p.latitude;
      final dLng = s.location.longitude - p.longitude;
      final dist = dLat * dLat + dLng * dLng;
      if (dist < bestDist) {
        bestDist = dist;
        best = s.city;
      }
    }
    return best;
  }

  /// All spots in the selected area.
  List<Spot> get visible => all.where(inRegion).toList();

  Spot? byId(String id) {
    for (final s in all) {
      if (s.id == id) return s;
    }
    return null;
  }

  Future<void> load() async {
    try {
      final raw = await rootBundle.loadString('assets/spots.json');
      final j = jsonDecode(raw) as Map<String, dynamic>;
      _builtIn = (j['spots'] as List)
          .map((e) => Spot.fromJson((e as Map).cast<String, dynamic>()))
          .toList();

      final prefs = await SharedPreferences.getInstance();
      _favorites = (prefs.getStringList(_favKey) ?? const []).toSet();
      final userRaw = prefs.getString(_userKey);
      if (userRaw != null) {
        _user = (jsonDecode(userRaw) as List)
            .map((e) => Spot.fromJson((e as Map).cast<String, dynamic>()))
            .toList();
      }
    } catch (e) {
      _error = 'Could not load spots: $e';
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> toggleFavorite(String id) async {
    if (!_favorites.remove(id)) _favorites.add(id);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_favKey, _favorites.toList());
  }

  Future<void> addUserSpot(Spot spot) async {
    _user = [..._user, spot];
    _favorites.add(spot.id);
    notifyListeners();
    await _saveUser();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_favKey, _favorites.toList());
  }

  Future<void> deleteUserSpot(String id) async {
    _user = _user.where((s) => s.id != id).toList();
    _favorites.remove(id);
    notifyListeners();
    await _saveUser();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_favKey, _favorites.toList());
  }

  Future<void> _saveUser() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _userKey, jsonEncode(_user.map((s) => s.toJson()).toList()));
  }
}
