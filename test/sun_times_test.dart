import 'package:flutter_test/flutter_test.dart';
import 'package:dallas_shoot_spots/services/sun_times.dart';

void main() {
  // Downtown Dallas
  const lat = 32.7790, lng = -96.8000;

  test('sun is high at solar noon in June and below horizon at midnight', () {
    // ~18:30 UTC is close to solar noon in Dallas in June.
    final noon = DateTime.utc(2026, 6, 21, 18, 30);
    final midnight = DateTime.utc(2026, 6, 21, 6, 0);
    expect(SunCalculator.elevation(noon, lat, lng), greaterThan(75));
    expect(SunCalculator.elevation(midnight, lat, lng), lessThan(-20));
  });

  test('golden and blue hours come in the right order', () {
    final t = SunCalculator.forDay(DateTime(2026, 12, 13), lat, lng);
    expect(t.sunrise, isNotNull);
    expect(t.sunset, isNotNull);
    expect(t.morningBlue!.end.isAfter(t.morningBlue!.start), isTrue);
    expect(t.morningGolden!.start.isAtSameMomentAs(t.morningBlue!.end), isTrue);
    expect(t.sunrise!.isAfter(t.morningGolden!.start), isTrue);
    expect(t.sunset!.isAfter(t.sunrise!), isTrue);
    expect(t.eveningBlue!.start.isAtSameMomentAs(t.eveningGolden!.end), isTrue);
  });

  test('December day length in Dallas is about 10 hours', () {
    final dec = SunCalculator.forDay(DateTime(2026, 12, 13), lat, lng);
    final hours = dec.sunset!.difference(dec.sunrise!).inMinutes / 60;
    expect(hours, closeTo(10.0, 0.3)); // 7:21 to 17:23 CST
  });
}
