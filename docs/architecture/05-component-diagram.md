# 5 — Component Diagram

The app is **Clean Architecture** per feature: `presentation` (pages + BLoC) → `domain` (use cases + repository interfaces + entities) → `data` (repository impls + data sources + models) → external services. Dependencies point inward; `domain` knows nothing about Flutter or Firebase.

## Layered component view

```mermaid
flowchart TB
    subgraph EXT[External services]
        FBAuth[(Firebase Auth)]
        FS[(Cloud Firestore)]
        VPS[/VPS HTTP: stream start/stop/]
        WS[/VPS WebSocket: location/]
        GMaps[(Google Maps / Places)]
        Geo[(Geolocator GPS)]
        RTMP[[rtmp_broadcaster camera]]
        YT[[youtube_player_flutter]]
    end

    subgraph PRES[Presentation]
        Pages[Pages / Widgets]
        Blocs[BLoCs]
    end

    subgraph DOM[Domain]
        UC[Use cases]
        RepoI[Repository interfaces]
        Ent[Entities + enums]
    end

    subgraph DATA[Data]
        RepoImpl[Repository impls]
        DS[Remote data sources]
        Models[Models - from/to Firestore]
    end

    Pages --> Blocs
    Blocs --> UC
    UC --> RepoI
    RepoImpl -.implements.-> RepoI
    RepoImpl --> DS
    DS --> Models
    Models --> Ent

    DS --> FBAuth
    DS --> FS
    DS --> VPS
    DS --> WS
    DS --> GMaps
    Blocs --> Geo
    Pages --> RTMP
    Pages --> YT

    DI[[get_it service locator]] -.wires.-> Blocs
    DI -.wires.-> UC
    DI -.wires.-> RepoImpl
    DI -.wires.-> DS

    Router[[go_router AppRouter]] --> Pages
    Blocs -- AuthBloc state --> Router
```

## Dependency injection

`main()` calls `initDependencyInjection()` ([injection_container.dart](../../lib/core/util/injection_container.dart)) which registers global singletons (`FirebaseAuth`, `FirebaseFirestore`, `GoogleSignIn`, `http.Client`) then each feature module:

| Module | File |
|--------|------|
| Auth | [auth_injection.dart](../../lib/core/util/auth_injection.dart) |
| Dashboard | [dashboard_injection.dart](../../lib/core/util/dashboard_injection.dart) |
| Booking wizard | [booking_wizard_injection.dart](../../lib/core/util/booking_wizard_injection.dart) |
| Guardian linking | [guardian_linking_injection.dart](../../lib/core/util/guardian_linking_injection.dart) |
| Profile | [profile_injection.dart](../../lib/core/util/profile_injection.dart) |
| Ride management | [ride_management_injection.dart](../../lib/core/util/ride_management_injection.dart) |

`AuthBloc` is a lazy singleton (one instance app-wide, also drives routing). Feature BLoCs are factories (fresh per page/route).

## Cross-feature data sharing

There is **no shared in-memory bus** between feature BLoCs — they coordinate purely through **Firestore documents**:

```mermaid
flowchart LR
    Booking["BookingWizard\n(guardian)"] -->|writes rides/{id}/rideStudents pending| FS[(Firestore rides)]
    FS -->|watch| Dispatch["RideDispatch\n(driver)"]
    Dispatch -->|startRide → status open| FS
    FS -->|watch| Active["ActiveRide\n(driver)"]
    Active -->|GPS + status writes| FS
    FS -->|fetch/watch| History["RideHistory / Tracking\n(guardian/teacher/driver)"]
    Active -. GPS via WS .-> VPS[/VPS/]
    VPS -. live location .-> Tracking
```

## External service usage by feature

| Feature | Firebase Auth | Firestore | VPS HTTP | VPS WS | Maps/Places | Geolocator | RTMP | YouTube |
|---------|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| Auth | ✅ | ✅ | | | | | | |
| Dashboard | | ✅ | | | | | | |
| Booking | | ✅ | | | ✅ (distance) | | | |
| Guardian linking | | ✅ | | | | | | |
| Profile | | ✅ | | | ✅ (map picker) | | | |
| Ride dispatch | | ✅ | | | | ✅ | | |
| Active ride | | ✅ | ✅ (stream start/stop) | ✅ (driver push) | | ✅ | ✅ | |
| Ride tracking | | ✅ | | ✅ (watch) | ✅ (map) | | | ✅ |
</content>
