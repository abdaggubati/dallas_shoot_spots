# DFW Shoot Spots

A Flutter app (iOS, Android, web, desktop) for finding photo and video
locations around Dallas and Fort Worth.

## What's in version 0.1

- **Map and list** of 57 starter spots (30 parks and gardens) across Dallas, Fort Worth and the DFW suburbs. Pick a city from the area menu (All DFW, Dallas, Fort Worth, Plano, Arlington and more). Filter by park, by view (skyline, sunrise, sunset, lake, wildflowers) and by shoot type, filterable by Portraits, Skyline,
  Urban and Video, with search.
- **Light times** for each spot and the next 7 days: blue hour, golden hour,
  sunrise and sunset. Calculated on the device, so it works offline.
- **Hourly weather** (temperature, cloud cover, rain chance, wind) from
  Open-Meteo, with golden-hour hours highlighted.
- **Permit and drone notes** per spot, with links to the official rules,
  FAA B4UFLY and LAANC.
- **Saved spots and your own spots**: tap the heart to save; long-press the
  map or tap "Add spot" to add a place with notes. Stored on the device.

## First run

You need Flutter 3.27 or newer.

Open a terminal in this folder and run these one at a time:

```
flutter create --org com.yourname --project-name dallas_shoot_spots .
flutter pub get
flutter test
flutter run
```

`flutter create .` adds the android, ios, web, macos and windows folders.
It does not overwrite the files in `lib/`.

To try it in a browser:

```
flutter run -d chrome
```

### Two platform settings to add after `flutter create`

1. **Android internet access for release builds.** In
   `android/app/src/main/AndroidManifest.xml`, add this line just above
   `<application`:

   ```xml
   <uses-permission android:name="android.permission.INTERNET"/>
   ```

2. **macOS (if you build for Mac).** In
   `macos/Runner/DebugProfile.entitlements` and `Release.entitlements`, add:

   ```xml
   <key>com.apple.security.network.client</key>
   <true/>
   ```

Then set `userAgentPackage` in `lib/config.dart` to your real package name
(for example `com.yourname.dallas_shoot_spots`).

## Project layout

```
assets/spots.json            starter spots (edit or add here)
lib/config.dart              map tiles, links, app name
lib/models/spot.dart         spot data model
lib/services/sun_times.dart  golden/blue hour math (NOAA formulas)
lib/services/weather_service.dart  Open-Meteo forecast
lib/services/spot_store.dart built-in + user spots, favorites
lib/screens/                 map, list, detail, add-spot screens
test/sun_times_test.dart     checks against known Dallas sun times
```

## Before you publish to the app stores

These matter because the app is meant to be public:

1. **Map tiles.** The free OpenStreetMap tile server does not allow heavy
   use by published apps. Sign up with a tile provider (MapTiler, Stadia
   Maps, Thunderforest and others have free tiers) and change `tileUrl` in
   `lib/config.dart`.
2. **Weather.** Open-Meteo is free for non-commercial use. If the app earns
   money (ads, paid tier), you need their commercial plan.
3. **Spot data.** Coordinates are approximate and the rules text is a
   starting guide. Walk each spot, fix the pin, and check the rules with
   the venue before launch. Add a "last checked" date per spot.
4. **Shared spots.** Right now spots a user adds stay on their phone. To
   let users share spots with everyone, add a backend (Firebase or
   Supabase are the easy choices), sign-in, and a way to review or report
   submissions.
5. **Store accounts and policies.** You need an Apple Developer account
   and a Google Play developer account, a privacy policy URL, and app
   icons and screenshots.
6. **Disclaimer.** Keep the in-app note that rules change and this isn't
   legal advice, especially for drones.

## Sources for the rules text

- City of Dallas commercial filming permits (Office of Special Events):
  https://dallascityhall.com/departments/office-special-events/Pages/Commercial-Filming.aspx
- Klyde Warren Park rules: https://www.klydewarrenpark.org/klyde-warren-park-rules
- Dallas Arboretum photography policy:
  https://www.dallasarboretum.org/visitor-information/planning-your-visit/photography-policies/
- FAA B4UFLY and LAANC: https://www.faa.gov/uas
- Fort Worth Parks photography permits:
  https://www.fortworthtexas.gov/departments/parks/services/park-reservation/photo-permits
- Sundance Square photo and film requests: https://sundancesquare.com/new-photo-form/
- Fort Worth Botanic Garden photography: https://fwbg.org/plan-a-visit/photography/
- Fort Worth film permits (Stockyards, Downtown, Panther Island): https://fortworth.com/film/film-permits

## Sample photos

On wide screens the spot page is split 70/30: details on the left, all photo
thumbnails on the right. Phones show a thumbnail strip on top. Tap any
thumbnail to open it full screen (close button, arrows, zoom, Esc to close).

Each spot shows nearby photos from Wikimedia Commons, found by location
(`lib/services/photo_service.dart`). They are free to use with credit, so the
app always shows the author and license under each photo. Change a spot's
`photoRadius` in `assets/spots.json` if its photos are off-topic (smaller) or
missing (bigger).

To show the actual Google Maps photos instead, use the Google Places API
(Place Photos). It needs a Google Cloud API key with billing, is charged per
request, and requires Google's attribution to be shown with each photo.

## Mobile web

The site adapts to phone screens: a shorter title, a compact area menu, a
round "+" button, scrollable spot previews, a thumbnail strip on spot pages
and swipe-to-browse photos. `web/index.html` and `web/manifest.json` give it
a proper name, icon and colors when someone uses "Add to Home Screen" on an
iPhone or Android phone.
