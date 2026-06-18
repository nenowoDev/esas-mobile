# ESAS Mobile (SDARY Pool)

Flutter mobile app for the **E-hailing School Transport / pooled ride** system —
the guardian (parent/teacher) and driver client. Part of the SDARY/ESAS FYP
alongside [`esas-web`](../esas-web) (admin console) and
[`esas_server`](../esas_server) (VPS streaming + GPS relay).

## Stack
- **Flutter** (Dart SDK `^3.10`), **BLoC** (`flutter_bloc`) for state, **get_it** DI, **go_router** routing.
- **Firebase**: `firebase_auth`, `cloud_firestore` (+ Google Sign-In).
- **Maps/GPS**: `google_maps_flutter`, `geolocator`, `geocoding`.
- **Streaming/telemetry**: `rtmp_broadcaster` (driver camera → RTMP), `web_socket_channel` (live GPS), `youtube_player_flutter` (watch feed).
- `url_launcher` (external navigation), `intl`, `fpdart` (Either/functional).

## Architecture (clean architecture, per feature)
```
lib/
  core/            router (go_router slices), DI (util/*_injection.dart), errors, theme
  shared/          domain entities + data models shared across features (User, Ride,
                   RideStudent, RouteStop, GuardianLink, Complaint, AppConfig, ...)
  features/<f>/
    domain/        entities, repositories (interfaces), usecases
    data/          datasources (Firestore/VPS), repositories (impl), models
    presentation/  blocs, pages, widgets
```
Features: `auth`, `dashboard`, `booking-wizard`, `ride_management` (dispatch +
active ride + tracking + history), `guardian-linking`, `profile`, `complaint`.

## Run
```bash
flutter pub get
flutter run                 # device/emulator
flutter analyze             # lint/type check
flutter build apk           # release Android build
```

## Configuration / keys
- **Google Maps API key (Android):** `android/app/src/main/AndroidManifest.xml` → `com.google.android.geo.API_KEY` = `${mapsApiKey}` (manifest placeholder). Maps SDK + Distance Matrix enabled.
- **Places/Distance key (Dart):** `lib/core/constant/apikeys.dart` → `ApiKeys.googleMapsPlacesKey` (used by `GoogleMapsDistanceService`; has a haversine fallback).
- **VPS host:** `esas-server.nenowo.dev` — HTTP `POST /stream/start|stop`, WS `/location/driver/{rideId}` and `/location/watch/{rideId}` (token via `?token=<firebase id token>`).
- **Firebase:** standard `google-services.json` / `firebase_options.dart`.
- **App config doc:** `/appConfig/default` must carry `schoolLocation` (GeoPoint), `schoolAddress`, `schoolName`, and `pricePerKm` (number; falls back to `kDefaultPricePerKm = 1.5`).

## Live location & feed model (cost-aware)
- **Live ride** → driver pushes GPS over **WebSocket** (buffered on the VPS, relayed to watchers); the ride doc `currentLocation` is heartbeated to Firestore every 30 s. No per-tick Firestore writes.
- **Completed ride** → the path is persisted once to `rides/{id}/locationLogs` as ~10k-point segments; readers **query Firestore** and replay. Saves reads (watchers) + writes (driver).
- Camera feed: driver streams RTMP → VPS → YouTube/HLS; watchers play `ride.youtubeUrl`.

## Docs
- `docs/` — `schemev2.md` (Firestore schema; see `audit-issues-2026-06.md §B` for wire-format reconciliations), `architecture/` (routes, state/sequence diagrams, known bugs), `firebaserules.md`, `todo.md`.
- SRS/SDD/STD live under `X:\UTM\Sem6\PSM1\PSM1-doc\Final` (use-case docs in `Final/SRS/`).
