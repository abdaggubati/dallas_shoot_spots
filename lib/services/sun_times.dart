import 'dart:math' as math;

/// A window of time, such as golden hour.
class TimeWindow {
  const TimeWindow(this.start, this.end);
  final DateTime start;
  final DateTime end;
}

/// Light times for one day at one place. All times are local to the device.
class LightTimes {
  const LightTimes({
    this.sunrise,
    this.sunset,
    this.morningBlue,
    this.morningGolden,
    this.eveningGolden,
    this.eveningBlue,
  });

  final DateTime? sunrise;
  final DateTime? sunset;
  final TimeWindow? morningBlue;
  final TimeWindow? morningGolden;
  final TimeWindow? eveningGolden;
  final TimeWindow? eveningBlue;
}

/// Sun position math (NOAA approximations). Works offline.
class SunCalculator {
  static const double _rad = math.pi / 180;

  /// Sun elevation in degrees above the horizon at [utc] for a place.
  static double elevation(DateTime utc, double lat, double lng) {
    final t = utc.toUtc();
    // Julian day
    final jd = t.millisecondsSinceEpoch / 86400000.0 + 2440587.5;
    final n = jd - 2451545.0;
    final jc = n / 36525.0;

    final l0 = (280.46646 + jc * (36000.76983 + jc * 0.0003032)) % 360;
    final m = 357.52911 + jc * (35999.05029 - 0.0001537 * jc);
    final e = 0.016708634 - jc * (0.000042037 + 0.0000001267 * jc);
    final c = math.sin(m * _rad) * (1.914602 - jc * (0.004817 + 0.000014 * jc)) +
        math.sin(2 * m * _rad) * (0.019993 - 0.000101 * jc) +
        math.sin(3 * m * _rad) * 0.000289;
    final trueLong = l0 + c;
    final omega = 125.04 - 1934.136 * jc;
    final appLong = trueLong - 0.00569 - 0.00478 * math.sin(omega * _rad);
    final obliq0 = 23 +
        (26 + (21.448 - jc * (46.815 + jc * (0.00059 - jc * 0.001813))) / 60) /
            60;
    final obliq = obliq0 + 0.00256 * math.cos(omega * _rad);
    final decl =
        math.asin(math.sin(obliq * _rad) * math.sin(appLong * _rad)) / _rad;

    final y = math.pow(math.tan(obliq * _rad / 2), 2).toDouble();
    final eqTime = 4 /
        _rad *
        (y * math.sin(2 * l0 * _rad) -
            2 * e * math.sin(m * _rad) +
            4 * e * y * math.sin(m * _rad) * math.cos(2 * l0 * _rad) -
            0.5 * y * y * math.sin(4 * l0 * _rad) -
            1.25 * e * e * math.sin(2 * m * _rad));

    final minutesUtc = t.hour * 60 + t.minute + t.second / 60.0;
    var trueSolarTime = (minutesUtc + eqTime + 4 * lng) % 1440;
    if (trueSolarTime < 0) trueSolarTime += 1440;
    var hourAngle = trueSolarTime / 4 - 180;
    if (hourAngle < -180) hourAngle += 360;

    final cosZenith = math.sin(lat * _rad) * math.sin(decl * _rad) +
        math.cos(lat * _rad) * math.cos(decl * _rad) * math.cos(hourAngle * _rad);
    final zenith = math.acos(cosZenith.clamp(-1.0, 1.0)) / _rad;
    return 90 - zenith;
  }

  /// Light times for the local calendar day of [day].
  ///
  /// Golden hour: sun between -4° and +6°. Blue hour: between -6° and -4°.
  /// Sunrise/sunset use -0.833° (refraction and the sun's radius).
  static LightTimes forDay(DateTime day, double lat, double lng) {
    final start = DateTime(day.year, day.month, day.day);
    // Sample every minute across the local day.
    final samples = <DateTime>[];
    final elev = <double>[];
    for (var i = 0; i <= 24 * 60; i++) {
      final t = start.add(Duration(minutes: i));
      samples.add(t);
      elev.add(elevation(t, lat, lng));
    }

    // First time the elevation crosses [level] going up (or down).
    DateTime? cross(double level, {required bool rising, bool fromNoon = false}) {
      var noon = 0;
      for (var i = 1; i < elev.length; i++) {
        if (elev[i] > elev[noon]) noon = i;
      }
      final from = fromNoon ? noon : 0;
      final to = fromNoon ? elev.length : noon + 1;
      for (var i = math.max(from, 1); i < to; i++) {
        final a = elev[i - 1], b = elev[i];
        final up = a < level && b >= level;
        final down = a > level && b <= level;
        if ((rising && up) || (!rising && down)) return samples[i];
      }
      return null;
    }

    TimeWindow? window(DateTime? a, DateTime? b) =>
        (a != null && b != null) ? TimeWindow(a, b) : null;

    final sunrise = cross(-0.833, rising: true);
    final sunset = cross(-0.833, rising: false, fromNoon: true);
    return LightTimes(
      sunrise: sunrise,
      sunset: sunset,
      morningBlue: window(cross(-6, rising: true), cross(-4, rising: true)),
      morningGolden: window(cross(-4, rising: true), cross(6, rising: true)),
      eveningGolden: window(
          cross(6, rising: false, fromNoon: true),
          cross(-4, rising: false, fromNoon: true)),
      eveningBlue: window(cross(-4, rising: false, fromNoon: true),
          cross(-6, rising: false, fromNoon: true)),
    );
  }
}
