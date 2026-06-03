# 8 — System Architecture Overview (Mobile + Server + Web)

A brief, cross-repo picture of the whole SDARY/ESAS platform: the Flutter mobile app, the Node VPS, and the Vue admin dashboard, plus how live tracking and video flow between them.

## Repos & roles

| Repo | Stack | Role |
|------|-------|------|
| `esas_mobile` | Flutter · flutter_bloc · get_it · Clean Architecture | Driver + parent/teacher app: booking, ride dispatch/execution, RTMP video, GPS push, live/historical tracking, complaints |
| `esas_server` | Node · Fastify · `ws` · firebase-admin · googleapis | VPS: YouTube/MediaMTX stream lifecycle (`/stream/*`), GPS WebSocket relay (`/location/*`), stale-ride recovery |
| `esas-web` | Vue 3 · Pinia · Vuetify · Firebase Web SDK · Google Maps JS | Admin console: users/drivers, rides, **live feeds (VODs + livestreams)**, ride tracking/monitoring, complaints, pricing |

Shared backend: **Firebase Auth** (identity) + **Cloud Firestore** (single source of truth). The mobile app and web admin both talk to Firestore directly; the VPS uses firebase-admin.

## Topology

```mermaid
flowchart TB
    subgraph Mobile[esas_mobile]
      Drv[Driver app]
      Grd[Parent/Teacher app]
    end
    subgraph Web[esas-web admin]
      Feeds[Feeds page]
      Track[Ride detail drawer]
    end
    subgraph VPS[esas_server]
      StreamAPI[/stream start/stop/]
      LocWS[location WS rooms]
    end
    FS[(Firestore)]
    YT[(YouTube Live + VOD)]
    MMTX[(MediaMTX / HLS)]

    Drv -- RTMP video --> MMTX
    MMTX -- relay --> YT
    Drv -- POST /stream/start|stop --> StreamAPI
    StreamAPI -- create/end broadcast --> YT
    StreamAPI -- writes youtubeUrl/hlsUrl/broadcastId --> FS
    Drv -- GPS frames (WS /location/driver) --> LocWS
    LocWS -- live frames (WS /location/watch) --> Grd
    LocWS -- live frames (WS /location/watch) --> Track
    LocWS -- batch save on ride end --> FS
    Drv <-- booking/ride docs --> FS
    Grd <-- booking/ride docs --> FS
    Web <-- read rides/users/complaints --> FS
    Track -- embeds --> YT
    Feeds -- embeds --> YT
```

## Tier 1 — Mobile (`esas_mobile`)
Clean Architecture per feature (`presentation` → `domain` → `data`), **flutter_bloc** for state, **get_it** for DI, **go_router** driven by `AuthBloc`. Details in [05-component-diagram.md](05-component-diagram.md) and the per-feature docs. Streaming specifics:
- **Video**: `rtmp_broadcaster` pushes RTMP to the VPS ingest URL from `/stream/start`.
- **GPS**: 5 s timer → `pushLocationLog` → WS `wss://…/location/driver/{rideId}?token=…` (Firestore heartbeat every 30 s; buffer flushed to `locationLogs` on WS failure).
- **Tracking** (guardian/teacher): `wss://…/location/watch/{rideId}?token=…` for live, or `locationLogs` segments for historical replay.

## Tier 2 — VPS (`esas_server`)
Fastify HTTP + a `ws` WebSocket server on the same port, fronted by nginx (TLS, WS upgrade).

| Area | File | Notes |
|------|------|-------|
| HTTP routes | `src/routes/stream.js` | `POST /stream/start` (idempotent — reuses existing broadcast), `POST /stream/stop`, `/health` |
| WebSocket | `src/routes/location-ws.js` | `/location/driver/{rideId}` (driver push), `/location/watch/{rideId}` (watchers). Auth via `?token=` or `Bearer` subprotocol → `authoriseWsConnection` |
| Auth | `src/middleware/auth.js` | `requireDriver` (HTTP), `authoriseWsConnection`/`extractWsToken` (WS). **Admins bypass** `isGuardianInRide` when `user.role` is `admin`/`operator` |
| Rooms | `src/services/location-room-manager.js` | In-memory `RideRoom` per ride: relays driver frames to watchers, sends `catchUp` to late joiners, batch-saves `locationLogs` on `endRide` |
| YouTube | `src/config/youtube.js` | Creates LiveBroadcast+LiveStream; `enableAutoStop: false` so camera pauses don't finalize the VOD; ends on `/stream/stop` |
| MediaMTX | `src/config/mediamtx.js` | RTMP ingest path + HLS output |
| Recovery | `src/services/startup-recovery.js` | On boot, reaps stale `open`/`full` rides (ends broadcast, completes ride, frees driver) |

WS message protocol: driver→server `{type:'location'|'end', …}`; server→client `{type:'connected'|'reconnected'|'saved'|'catchUp'|'location'|'ended'|'error'}`.

## Tier 3 — Web Admin (`esas-web`)
Vue 3 + Pinia stores + Vuetify, talking **directly to Firestore** via the Firebase Web SDK (no custom REST). Router guard (`plugins/router.ts`) gates on Firebase auth.

| Concern | Where |
|---------|-------|
| Auth | `stores/auth.store.ts` (Firebase Auth; admin role enforced by Firestore rules) |
| Rides data | `stores/ride.store.ts` — real-time `onSnapshot` on `/rides`; lazy `rideStudents` + `locationLogs` (segment-stitched) per ride |
| Live feeds | `pages/FeedsPage.vue` — lists **all** streams: live (`open`/`full` + `youtubeUrl`) and **VODs** (`completed` + `youtubeUrl`), YouTube embeds |
| Ride tracking | `components/RideDetailDrawer.vue` — live map + telemetry console + video |
| Live socket | `composables/useLocationSocket.ts` — `wss://…/location/watch/{rideId}?token=…`, handles `catchUp`+`location`, auto-reconnect |
| Map | `composables/useGoogleMap.ts` — live marker / historical path |

### Web live-tracking & feed architecture (the part that was flaky)
```mermaid
sequenceDiagram
    actor A as Admin
    participant FS as Firestore
    participant D as RideDetailDrawer
    participant WS as VPS /location/watch
    A->>FS: subscribe /rides (ride.store)
    A->>D: open a ride
    alt ride is open/full (LIVE)
        D->>FS: getIdToken()
        D->>WS: connect /location/watch/{rideId}?token=
        WS-->>D: catchUp[] then live location frames
        D->>D: setLiveMarker + telemetry console
    else ride is completed (HISTORICAL)
        D->>FS: load locationLogs (segments) → flatten
        D->>D: drawHistoricalPath
    end
```
Requirements for the **live** path to actually show movement:
1. The admin's Firestore `users/{uid}.role` must be `admin` (server WS bypass).
2. The server must be redeployed with the `guardianId → guardianIds` + auth fixes.
3. A **driver must be actively pushing** GPS on that ride — otherwise the socket connects but no frames arrive ("Awaiting WebSocket frame stream…"). Completed rides use Firestore `locationLogs`, not the socket.

The **Feeds** page shows every ride that has a `youtubeUrl` — live ones auto-play (muted), completed ones appear as paused VODs.

## End-to-end data flows

**Booking → ride lifecycle:** guardian books (`/rides/{id}` + `rideStudents` `pending`) → driver dispatch accepts → `startRide` (status `open`, `/stream/start`, stopOrder) → active ride (GPS WS + RTMP) → `completeRide` (status `completed`, `/stream/stop`, auto-reject leftover pending). Live location is in-memory on the VPS during the ride and **persisted to `locationLogs` only at ride end** (segmented).

**Video:** RTMP (phone) → MediaMTX → YouTube Live (`youtubeUrl` written to the ride doc). On completion the broadcast finalizes into a single VOD at the same URL.

## Cross-tier consistency notes
- Firestore is the contract between all three tiers; field names must match across mobile models, server (`firebase.js`), and web types (`types/*.ts`). The historical `guardianId`/`guardianIds` mismatch is the canonical example.
- `rideStatus` vocabulary is `pending | open | full | completed` everywhere (no `ongoing`).
- `locationLogs` are **segmented** (`{segmentIndex, entries[], count, createdAt}`); both mobile (`flattenSegments`) and web (`ride.store.loadLocationLogs`) read this shape.
</content>
