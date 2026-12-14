import 'package:latlong2/latlong.dart';

import '../config.dart';

/// Kinds of shoots a spot is good for.
enum ShootType {
  portrait('portrait', 'Portraits'),
  skyline('skyline', 'Skyline'),
  urban('urban', 'Urban'),
  video('video', 'Video');

  const ShootType(this.key, this.label);
  final String key;
  final String label;

  static ShootType? fromKey(String key) {
    for (final t in ShootType.values) {
      if (t.key == key) return t;
    }
    return null;
  }
}

/// What you can see from a spot (used for the "Park views" filters).
enum ViewFeature {
  skylineView('skylineView', 'Skyline view', 'city skyline'),
  sunrise('sunrise', 'Sunrise', 'sunrise'),
  sunset('sunset', 'Sunset', 'sunset'),
  water('water', 'Lake / water', 'lake or water'),
  flowers('flowers', 'Wildflowers', 'flowers');

  const ViewFeature(this.key, this.label, this.phrase);
  final String key;
  final String label;
  final String phrase;

  static ViewFeature? fromKey(String key) {
    for (final f in ViewFeature.values) {
      if (f.key == key) return f;
    }
    return null;
  }
}

/// Drone situation at a spot.
enum DroneStatus {
  authorization('authorization', 'FAA authorization needed'),
  permit('permit', 'Permit + FAA authorization'),
  avoid('avoid', 'Avoid flying here'),
  unknown('unknown', 'Check before flying');

  const DroneStatus(this.key, this.label);
  final String key;
  final String label;

  static DroneStatus fromKey(String? key) {
    for (final s in DroneStatus.values) {
      if (s.key == key) return s;
    }
    return DroneStatus.unknown;
  }
}

class PermitInfo {
  const PermitInfo({
    required this.personal,
    required this.commercial,
    this.url,
  });

  final String personal;
  final String commercial;
  final String? url;

  factory PermitInfo.fromJson(Map<String, dynamic> j) => PermitInfo(
        personal: j['personal'] as String? ?? '',
        commercial: j['commercial'] as String? ?? '',
        url: j['url'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'personal': personal,
        'commercial': commercial,
        if (url != null) 'url': url,
      };
}

class DroneInfo {
  const DroneInfo({required this.status, required this.note});

  final DroneStatus status;
  final String note;

  factory DroneInfo.fromJson(Map<String, dynamic> j) => DroneInfo(
        status: DroneStatus.fromKey(j['status'] as String?),
        note: j['note'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {'status': status.key, 'note': note};
}

class Spot {
  const Spot({
    required this.id,
    required this.name,
    required this.area,
    required this.location,
    required this.types,
    required this.bestTime,
    required this.tips,
    required this.parking,
    required this.access,
    required this.permit,
    required this.drone,
    this.region = 'Dallas',
    this.city = 'Dallas',
    this.photoRadius = 250,
    this.features = const {},
    this.park = false,
    this.userAdded = false,
    this.notes = '',
  });

  /// Broad part of the metroplex (kept for older data).
  final String region;

  /// City or suburb name, used by the area menu (e.g. 'Plano').
  final String city;

  /// How far around the pin to look for sample photos, in meters.
  /// Bigger for large parks and gardens.
  final int photoRadius;

  /// Views from this spot: skyline, sunrise, sunset, water, flowers.
  final Set<ViewFeature> features;

  /// True for parks, gardens and nature areas.
  final bool park;

  final String id;
  final String name;
  final String area;
  final LatLng location;
  final Set<ShootType> types;
  final String bestTime;
  final List<String> tips;
  final String parking;
  final String access;
  final PermitInfo permit;
  final DroneInfo drone;

  /// True for spots the user created on their device.
  final bool userAdded;

  /// Free-text notes (used for user-added spots).
  final String notes;

  factory Spot.fromJson(Map<String, dynamic> j) => Spot(
        id: j['id'] as String,
        name: j['name'] as String,
        area: j['area'] as String? ?? '',
        location: LatLng(
          (j['lat'] as num).toDouble(),
          (j['lng'] as num).toDouble(),
        ),
        types: ((j['types'] as List?) ?? const [])
            .map((e) => ShootType.fromKey(e as String))
            .whereType<ShootType>()
            .toSet(),
        bestTime: j['bestTime'] as String? ?? '',
        tips: ((j['tips'] as List?) ?? const []).cast<String>(),
        parking: j['parking'] as String? ?? '',
        access: j['access'] as String? ?? '',
        permit: PermitInfo.fromJson(
            (j['permit'] as Map?)?.cast<String, dynamic>() ?? const {}),
        drone: DroneInfo.fromJson(
            (j['drone'] as Map?)?.cast<String, dynamic>() ?? const {}),
        region: j['region'] as String? ??
            regionFor(
                (j['lat'] as num).toDouble(), (j['lng'] as num).toDouble()),
        city: j['city'] as String? ?? j['region'] as String? ?? 'Dallas',
        photoRadius: (j['photoRadius'] as num?)?.toInt() ?? 250,
        features: ((j['features'] as List?) ?? const [])
            .map((e) => ViewFeature.fromKey(e as String))
            .whereType<ViewFeature>()
            .toSet(),
        park: j['park'] as bool? ?? false,
        userAdded: j['userAdded'] as bool? ?? false,
        notes: j['notes'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'area': area,
        'lat': location.latitude,
        'lng': location.longitude,
        'types': types.map((t) => t.key).toList(),
        'bestTime': bestTime,
        'tips': tips,
        'parking': parking,
        'access': access,
        'permit': permit.toJson(),
        'drone': drone.toJson(),
        'region': region,
        'city': city,
        'photoRadius': photoRadius,
        'features': features.map((f) => f.key).toList(),
        'park': park,
        'userAdded': userAdded,
        'notes': notes,
      };
}

/// The area of the metroplex whose center is nearest to a point.
String regionFor(double latitude, double longitude) {
  var best = 'Dallas';
  var bestDist = double.infinity;
  for (final r in AppConfig.regions) {
    if (r.name == AppConfig.allDfw.name) continue;
    final dLat = r.center.latitude - latitude;
    final dLng = r.center.longitude - longitude;
    final dist = dLat * dLat + dLng * dLng;
    if (dist < bestDist) {
      bestDist = dist;
      best = r.name;
    }
  }
  return best;
}
