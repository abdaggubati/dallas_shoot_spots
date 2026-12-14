import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:dallas_shoot_spots/models/spot.dart';

void main() {
  test('starter spots load and survive a save/load round trip', () {
    final raw = File('assets/spots.json').readAsStringSync();
    final list = (jsonDecode(raw)['spots'] as List)
        .map((e) => Spot.fromJson((e as Map).cast<String, dynamic>()))
        .toList();

    expect(list.length, greaterThanOrEqualTo(55));
    expect(list.map((s) => s.id).toSet().length, list.length,
        reason: 'spot ids must be unique');

    for (final s in list) {
      // Inside the greater Dallas area.
      expect(s.location.latitude, inInclusiveRange(32.2, 33.4));
      expect(s.location.longitude, inInclusiveRange(-97.9, -96.3));
      expect(s.types, isNotEmpty, reason: s.name);

      final again = Spot.fromJson(
          jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);
      expect(again.name, s.name);
      expect(again.types, s.types);
      expect(again.drone.status, s.drone.status);
      expect(again.features, s.features, reason: s.name);
      expect(again.park, s.park, reason: s.name);
      expect(again.city, s.city, reason: s.name);
      expect(s.city, isNotEmpty, reason: s.name);
    }
  });
}
