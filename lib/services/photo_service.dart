import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

/// One openly licensed photo, with the credit line we must show.
class SpotPhoto {
  const SpotPhoto({
    required this.thumbUrl,
    required this.largeUrl,
    required this.pageUrl,
    required this.author,
    required this.license,
  });

  final String thumbUrl; // ~400 px wide, for grids
  final String largeUrl; // up to ~1600 px wide, for the full-screen viewer
  final String pageUrl; // Commons page with full credit and license
  final String author;
  final String license;

  /// Kept for older widgets.
  String get imageUrl => thumbUrl;

  String get credit =>
      '${author.isEmpty ? 'Unknown author' : author} · $license · Wikimedia Commons';
}

/// Finds photos taken near a spot on Wikimedia Commons (free, no API key).
///
/// Each photo is under a free license that requires credit, so always show
/// [SpotPhoto.credit] with the image and link to [SpotPhoto.pageUrl].
class PhotoService {
  PhotoService._();
  static final instance = PhotoService._();

  static const _thumbWidth = 400;
  static const _largeWidth = 1600;

  final _client = http.Client();
  final _cache = <String, Future<List<SpotPhoto>>>{};

  Future<List<SpotPhoto>> near(LatLng p,
      {int radiusMeters = 250, int max = 30}) {
    final key = '${p.latitude},${p.longitude},$radiusMeters,$max';
    final future =
        _cache.putIfAbsent(key, () => _fetch(p, radiusMeters, max));
    // On a network error, forget it so the next visit tries again.
    future.catchError((Object _) {
      _cache.remove(key);
      return <SpotPhoto>[];
    });
    return future;
  }

  Future<List<SpotPhoto>> _fetch(LatLng p, int radius, int max) async {
    final uri = Uri.https('commons.wikimedia.org', '/w/api.php', {
      'action': 'query',
      'format': 'json',
      'origin': '*', // CORS for the web build
      'generator': 'geosearch',
      'ggsnamespace': '6', // files
      'ggscoord': '${p.latitude}|${p.longitude}',
      'ggsradius': '${radius.clamp(10, 10000)}',
      'ggslimit': '${(max * 2).clamp(10, 100)}',
      'prop': 'imageinfo',
      'iiprop': 'url|mime|size|extmetadata',
      'iiurlwidth': '$_thumbWidth',
    });

    // Wikimedia asks apps to identify themselves. Browsers don't allow
    // setting User-Agent, so only send it from the mobile/desktop apps.
    final headers = kIsWeb
        ? const <String, String>{}
        : const {'User-Agent': 'DFWShootSpots/0.4 (personal project)'};

    final res = await _client
        .get(uri, headers: headers)
        .timeout(const Duration(seconds: 12));
    if (res.statusCode != 200) return const [];

    final pages =
        ((jsonDecode(res.body) as Map)['query'] as Map?)?['pages'] as Map?;
    if (pages == null) return const [];

    final list = pages.values.cast<Map>().toList()
      ..sort((a, b) => ((a['index'] as num?) ?? 0)
          .compareTo((b['index'] as num?) ?? 0)); // nearest first

    final photos = <SpotPhoto>[];
    for (final page in list) {
      final info = (page['imageinfo'] as List?)?.cast<Map>().firstOrNull;
      if (info == null) continue;
      final mime = info['mime'] as String? ?? '';
      if (mime != 'image/jpeg' && mime != 'image/png') continue;

      final original = info['url'] as String? ?? '';
      final thumb = (info['thumburl'] as String?) ?? original;
      if (thumb.isEmpty) continue;
      final width = (info['width'] as num?)?.toInt() ?? 0;
      // Commons makes any thumbnail size by changing "/400px-" in the URL.
      final large = width > _largeWidth && thumb.contains('/${_thumbWidth}px-')
          ? thumb.replaceFirst('/${_thumbWidth}px-', '/${_largeWidth}px-')
          : original;

      final meta = (info['extmetadata'] as Map?) ?? const {};
      String metaValue(String k) =>
          _stripHtml(((meta[k] as Map?)?['value'] as String?) ?? '');
      final license = metaValue('LicenseShortName');

      photos.add(SpotPhoto(
        thumbUrl: thumb,
        largeUrl: large.isEmpty ? thumb : large,
        pageUrl: info['descriptionurl'] as String? ?? '',
        author: metaValue('Artist'),
        license: license.isEmpty ? 'See license' : license,
      ));
      if (photos.length >= max) break;
    }
    return photos;
  }

  static String _stripHtml(String s) => s
      .replaceAll(RegExp(r'<[^>]*>'), '')
      .replaceAll('&amp;', '&')
      .replaceAll('&nbsp;', ' ')
      .trim();
}
