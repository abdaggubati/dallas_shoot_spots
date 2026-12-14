import 'package:latlong2/latlong.dart';

/// A part of the metroplex the user can switch to.
class Region {
  const Region(this.name, this.center, this.zoom);
  final String name; // matches Spot.region; 'All DFW' shows everything
  final LatLng center;
  final double zoom;
}

/// App-wide settings. Change these before publishing.
class AppConfig {
  static const appName = 'DFW Shoot Spots';

  static const allDfw = Region('All DFW', LatLng(32.7500, -97.1000), 8.8);
  static const regions = [
    allDfw,
    Region('Dallas', LatLng(32.7900, -96.8000), 11.5),
    Region('Fort Worth', LatLng(32.7600, -97.3500), 11.5),
    Region('North DFW', LatLng(33.0900, -96.8500), 10.2), // Plano, Frisco, McKinney, Denton
    Region('Mid-Cities', LatLng(32.8500, -97.0500), 10.5), // Irving, Grapevine, Arlington
    Region('East DFW', LatLng(32.8800, -96.5500), 10.5), // Rockwall, Garland
    Region('South DFW', LatLng(32.4800, -96.8500), 9.8), // Cedar Hill, Waxahachie, Ennis
    Region('West DFW', LatLng(32.6000, -97.7000), 10.0), // Granbury, Weatherford
  ];

  /// Default pin for "Add spot" when no point was picked.
  static const dallas = LatLng(32.7790, -96.8000);

  /// Map tiles.
  ///
  /// The public OpenStreetMap tile server is fine while you develop, but its
  /// usage policy does not allow heavy use by published apps. Before release,
  /// switch to a tile provider with an API key (for example MapTiler, Stadia
  /// Maps or Thunderforest) and put its URL template here.
  static const tileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const tileAttribution = '© OpenStreetMap contributors';

  /// Must match your app's package name (used in the tile request header).
  static const userAgentPackage = 'com.example.dallas_shoot_spots';

  /// Official links shown on every spot's rules section.
  static const b4uflyUrl = 'https://www.faa.gov/uas/getting_started/b4ufly';
  static const laancUrl = 'https://www.faa.gov/uas/getting_started/laanc';
  static const dallasFilmPermitUrl =
      'https://dallascityhall.com/departments/office-special-events/Pages/Commercial-Filming.aspx';
  static const fortWorthParkPermitUrl =
      'https://www.fortworthtexas.gov/departments/parks/services/park-reservation/photo-permits';
}
