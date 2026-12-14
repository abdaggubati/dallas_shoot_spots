import 'dart:convert';

import 'package:http/http.dart' as http;

/// One hour of forecast.
class HourForecast {
  const HourForecast({
    required this.time,
    required this.tempF,
    required this.cloudCover,
    required this.rainChance,
    required this.windMph,
    required this.code,
  });

  final DateTime time;
  final double tempF;
  final int cloudCover; // %
  final int rainChance; // %
  final double windMph;
  final int code; // WMO weather code

  String get summary => describeWeatherCode(code);
}

/// Short text for a WMO weather code.
String describeWeatherCode(int code) {
  if (code == 0) return 'Clear';
  if (code <= 2) return 'Partly cloudy';
  if (code == 3) return 'Overcast';
  if (code == 45 || code == 48) return 'Fog';
  if (code >= 51 && code <= 57) return 'Drizzle';
  if (code >= 61 && code <= 67) return 'Rain';
  if (code >= 71 && code <= 77) return 'Snow';
  if (code >= 80 && code <= 82) return 'Showers';
  if (code >= 95) return 'Thunderstorms';
  return 'Mixed';
}

/// Forecast from Open-Meteo (no API key).
///
/// Open-Meteo is free for non-commercial use. A public app that earns money
/// needs one of their paid plans: see https://open-meteo.com/en/pricing
class WeatherService {
  WeatherService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const _host = 'api.open-meteo.com';

  Future<List<HourForecast>> hourly(double lat, double lng) async {
    final uri = Uri.https(_host, '/v1/forecast', {
      'latitude': lat.toStringAsFixed(4),
      'longitude': lng.toStringAsFixed(4),
      'hourly':
          'temperature_2m,cloud_cover,precipitation_probability,wind_speed_10m,weather_code',
      'temperature_unit': 'fahrenheit',
      'wind_speed_unit': 'mph',
      'timezone': 'auto',
      'forecast_days': '7',
    });
    final res = await _client.get(uri).timeout(const Duration(seconds: 12));
    if (res.statusCode != 200) {
      throw Exception('Weather service returned ${res.statusCode}');
    }
    final j = jsonDecode(res.body) as Map<String, dynamic>;
    final h = j['hourly'] as Map<String, dynamic>;
    final times = (h['time'] as List).cast<String>();

    num at(String key, int i) => ((h[key] as List)[i] as num?) ?? 0;

    return [
      for (var i = 0; i < times.length; i++)
        HourForecast(
          // Times come back in the spot's local zone (America/Chicago).
          time: DateTime.parse(times[i]),
          tempF: at('temperature_2m', i).toDouble(),
          cloudCover: at('cloud_cover', i).round(),
          rainChance: at('precipitation_probability', i).round(),
          windMph: at('wind_speed_10m', i).toDouble(),
          code: at('weather_code', i).round(),
        ),
    ];
  }
}
