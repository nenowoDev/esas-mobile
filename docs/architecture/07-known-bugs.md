# 7 — Known Bugs & Smells (mobile)

Status as of the 2026-06-08 refactor pass. `file:line` references are clickable.
Legend: ✅ fixed · 🔴 open/broken · 🟠 risky · 🟡 minor · 🧹 smell · ⛔ server-side (out of mobile scope).

---

## ✅ Fixed

### Streaming / tracking (earlier session)
1. ✅ **WS dialled port 0** — `connectLocationSocket` / `_connectWatchSocket` now pass `port: 443`.
2. ✅ **RTMP `rtmpUrl` never reached state** — hydrated in `ActiveRideBloc._onStarted` via `requestStreamUrls`.
3. ✅ **WS auth subprotocol rejected (HTTP 400)** — token moved to `?token=` query param on both sockets.
4. ✅ **Inverted camera lifecycle guard** — `active_ride_page.dart` condition corrected.
5. ✅ **History only read segment docs** — `fetchLocationHistory` now reads segment **and** flat docs.
6. ✅ **Catch-up emitted one event per point** — single `_CatchUpReceived` batch.

### Refactor pass
7. ✅ **B2 — Dashboard pushed undefined routes** — removed the broken "System Diagnostics" sheet (`/profile-debug-center`, `/booking-debug`) from `dashboard_page.dart`.
8. ✅ **B3 — Availability toggle ignored persisted state** — `DashboardPage` now takes `initialIsAvailable` (seeded from `user.isAvailable` in `dashboard_routes.dart`) and the success state overrides it after a toggle.
9. ✅ **B4 — Booking state missed `props`** — `pickupLocationAddress`, `dropOffLocationAddress`, `distanceInKm` added to `BookingWizardState.props`.
10. ✅ **B5 — Dead auto-resume code** — removed `DashboardCheckActiveRideRouting`, `DashboardNavigateToActiveRide`, and the unused `CleanupEmptyActiveRide` wiring from `DashboardBloc` + DI. (Route shell already handles resume.)
11. ✅ **B6 — `distanceInKm` hard cast** — `ride_student_model.dart` now uses `(… as num).toDouble()`.
12. ✅ **B7 — `GuardianLink` equality** — `studentId` + `studentSnapshot` added to `props`.
13. ✅ **B9 — Teacher workspace dead code** — `_resolveDashboardWorkspace` simplified to driver-vs-guardian; unreachable `_buildTeacherWorkspace` removed.
14. ✅ **B10 — Historical video showed LIVE badge** — `_VideoSection` takes `isLive` from `state.mode`; header label switches to "Stream Recording" for completed rides.
15. ✅ **B12 — Equatable omissions** — added `seatCapacity` (VehicleInfo), `paymentTime` (RidePayment), `tripDirection`/`stopTarget` (RouteStop), `distanceInKm` (RideStudent).
16. ✅ **Lint cleanup** — removed unused `_arrivedStopSeq`, removed unreachable `switch` default in `ride_history_card.dart`, adopted null-aware map elements (`'key': ?value`) in the data source. `flutter analyze` now reports **no issues**.

### Pricing
17. ✅ **B11 — Real fare pricing** — replaced the hardcoded fare. Fare is now `distanceInKm × pricePerKm`, where distance comes from the Google Distance Matrix API (`GoogleMapsDistanceService`, now with a haversine fallback so a network blip never yields a 0 fare) and `pricePerKm` is read from `appConfig/default.pricePerKm` via the new `GetPricePerKm` use case. **Action needed:** set a `pricePerKm` (number) field on the `appConfig/default` Firestore doc; absent it, the app falls back to `kDefaultPricePerKm = 1.5`.
17b. ✅ **B11b — Hardcoded school label** — the literal `"School Location HQ"` is gone; the new `GetSchoolAddress` use case reads `appConfig/default.schoolAddress` (cached in booking state, fallback `"School"`). `booking_wizard_bloc.dart`, `get_school_address.dart`.

### Active ride
18. ✅ **B14 — "Complete Ride" stuck disabled after all drop-offs** — `canCompleteRide` required *every* `rideStudent` to be terminal (`droppedOff`/`cancelled`/`rejected`), so a stray **`pending` incoming booking** (a guardian requesting a seat mid-ride, which has no stop yet) trapped the driver even though all stops were done. Re-gated on the route: complete is allowed once **all stops are completed** and **no passenger is `accepted`/`pickedUp`** (aboard/awaiting). `active_ride_state.dart` `canCompleteRide`.

### Profile / booking / web pass
19. ✅ **Profile home address not shown** — the save wrote `users/{id}.savedHomeAddress`, but `User`/`UserModel` had no such field and the page only read `currentLocation`. Added `savedHomeAddress` to the entity/model (read-only in `toFirestore` so generic saves don't wipe it) and hydrate the label/address/map from it. Also **gated the address section to parents only** (teachers no longer see it).
20. ✅ **Booking wizard slow** — school location is now fetched **once** at wizard start (concurrently with price + students) and cached in state, so the address and route steps no longer re-read `appConfig`; the available-drivers check is now parallelized (was N+1 sequential reads).
21. ✅ **Booking distance 0.0 km** — the Distance Matrix call falls back to a haversine estimate (added earlier), so a denied/Places-only API key no longer yields 0. A literal 0 now only means the home and school coordinates are identical (data) — verify `appConfig.schoolLocation` is distinct from the saved home coords, and enable the **Distance Matrix API** on the key for road-accurate distances.
22. ✅ **Web feeds only showed live rides** — `FeedsPage.vue` now lists **all** streams: live (`open`/`full`) and **VODs** (`completed`), with LIVE/VOD badges; live auto-plays, VODs start paused. Fixed a pre-existing `router.ts` typecheck error too.

### Driver / web / server pass (2026-06-13)
23. ✅ **Driver ride-history filter broken** — the driver path filtered **server-side** (`where('driverId') + where('rideStatus'/'createdAt') + orderBy`), needing composite indexes that aren't provisioned, so every filter (and likely the base load) threw `FAILED_PRECONDITION`. Now a single `where('driverId')` query + **client-side sort/filter** (no index). Also made the date-range "to" inclusive of the whole day. `ride_history_remote_data_source.dart`.
24. ✅ **Driver vehicle not editable** — added a **Vehicle Information** section (plate/model/color/seats) to the profile for drivers; saves back to `vehicleInfo`. `profile_page.dart`.
25. ✅ **Active-ride top bar overflow** — the right cluster (Go Live + 2 camera icons + on-board chip + LIVE badge) overflowed on narrow screens (the camera-switch button tipped it over). Wrapped in `Expanded` + `FittedBox(scaleDown)` so it never overflows. `active_ride_page.dart`.
26. ✅ **Web ride-detail map disappeared** — a contained-modal change (max-width/86vh) collapsed the flex height chain so the Google Map container became 0px. **Reverted to fullscreen.** `RideDetailDrawer.vue`.
27. ✅ **Web historical polyline could zig-zag** — `ride.store.loadLocationLogs` now sorts flattened points by `timestamp` (parity with mobile `flattenSegments`).
28. ✅ **Student import** — new CSV/TSV/Markdown-table import (paste or file) on the Guardian Links page → batched Firestore writes to `/students`. `ImportStudentsDialog.vue` + `student.store.importStudents`.
29. ✅ **My Complaints view** — parents can now see their filed complaints (live, Open/Resolved). `MyComplaintsBloc` + `my_complaints_page.dart` + `/my-complaints` dashboard card.
30. ✅ **Stream lifecycle (server)** — `enableAutoStop: false` (single VOD), driver-reconnect window 5→**20 min**, and `batchSaveLocationLogs` continues `segmentIndex` from the existing max (no collision on a second save). **Needs Docker redeploy.**

### Auth pass (2026-06-12)
31. ✅ **Google sign-in bounced back to login (onboarding never stuck)** — for a first-time Google user, `signInWithCredential` creates a Firebase session, so the always-on `watchCurrentUser` stream reads `/users/{uid}`, finds **no doc**, and emits `null` → `AuthUnauthenticated`, which **raced with and clobbered** the `AuthOAuthOnboardingRequired` emitted by the same flow (and kept re-firing because the doc stays absent). **Fixed:** added a sticky `_oauthOnboardingPending` flag in `AuthBloc`; while set, a `null` profile emission re-asserts `AuthOAuthOnboardingRequired` instead of `Unauthenticated`. Cleared on auth/login/onboard-complete/logout. Scoped to the Google flow so email registration (which also briefly has no doc) is unaffected. `auth_bloc.dart`.
32. ✅ **OAuth onboarding page was a stub** — even once routing worked, `/oauth-onboarding` rendered only placeholder text, so a Google user **could not finish**. **Fixed:** built the real profile form (role picker parent/teacher/driver, name prefilled from Google, phone, driver vehicle block) → `AuthCompleteOnboardingRequested`; plus a "Cancel and sign out" for orphaned sessions. `oauth_onboarding_page.dart`.
33. ✅ **Forgot-password dialog overflowed** — the reset-email `AlertDialog`'s `Column` couldn't shrink when the keyboard opened, throwing a RenderFlex overflow. **Fixed:** wrapped the dialog content in a `SingleChildScrollView`. `login_page.dart`.

### Ride-tracking replay pass (2026-06-12)
34. ✅ **Replay "teleported" (mobile) → rebuilt to match the web** — two root causes: **(a)** for a guardian/teacher viewer the replay advanced `replayIndex` against the **sliced** window but `visibleTrail`/marker read the **full** `locationHistory`, so the marker was indexed into a different list than it walked through; **(b)** the replay was **point-indexed** (equal wall-time per GPS point regardless of the real gap) and the marker **snapped** to each point, whereas the web is **time-interpolated**. **Fixed by porting the web model to mobile:** replaced `replayIndex:int` with `replayProgress:double` (0..1 over the recorded-time span of the unified `replayHistory`); a `replayHead` getter binary-searches the surrounding points and **lerps position by recorded timestamp** (heading via bearing), so each ~5 s poll gap glides; whole window plays in 24 s at 1× (`_kReplayBaseMs`), ~30 fps, speeds `[0.5,1,2,4,8]` — identical to the web. Added timeline **scrubbing** (`RideTrackingReplaySeeked`) + an mm:ss clock; isolated the map/controls behind nested `BlocBuilder`s (+ outer `buildWhen`) so only they rebuild at frame rate. Web gained `0.5×` for parity. `ride_tracking_{state,bloc,event}.dart`, `ride_tracking_page.dart`, `ride_map_view.dart`, web `RideDetailDrawer.vue`.

### Verified — not bugs
- **Active-ride stop checks** — the payment gate is correct (home stops require `paid` before completing; school stops don't). Only the *button UX* is clunky (Confirm opens one payment sheet at a time) — see open follow-up in [09-handoff.md](09-handoff.md).
- **Web live/historical tracking** — completed → Firestore `locationLogs`; open/full → WebSocket; polyline + markers correct.
- **B8** — `request_ride_seat.dart` resolves guardians via `getStudentGuardians` and passes them to `requestRideSeat`, so `rideStudents.guardianIds` **is** populated. No change needed.
- **B13** — `ProfilePage` already recovers from `ProfileActionSuccess` by re-dispatching `LoadUserProfileEvent`. Cosmetic only; left as-is.

---

### B1 ✅ Guardian/teacher LIVE tracking — server field mismatch (fixed server-side)
Server `isGuardianInRide` queried `guardianId` instead of the real `guardianIds`, closing the watcher WS with `4403` and falling back to an empty historical view (`0/0`). **Fixed on the server** (`esas_server`, by owner) on 2026-06-08. Mobile side was already correct.

---

## 🔴 / ⛔ Still open

_None outstanding in mobile scope as of 2026-06-12. Remaining open/deferred items (deploys, dead-code refactors, optional UX) are tracked in [09-handoff.md](09-handoff.md) and [`../audit-issues-2026-06.md`](../audit-issues-2026-06.md)._

---

## Server-side streaming lifecycle ✅

### ✅ Premature YouTube VOD when toggling Go Live / Stop
The YouTube broadcast was created with `enableAutoStop: true` (`esas_server/src/config/youtube.js`), so YouTube finalized the VOD the instant the RTMP ingest dropped — every time the driver pressed "Stop Stream" mid-ride — and "Go Live" couldn't resume the completed broadcast. **Mobile was already correct** (Stop only stops the local RTMP push; `/stream/stop` is sent only at ride completion). **Fixed (server):** set `enableAutoStop: false` — the broadcast now survives camera pauses and is finalized once by `/stream/stop` → a single VOD per ride.

### ✅ Stale-ride cleanup never ran (`startup-recovery.js`)
The boot-time recovery queried `rideStatus == 'ongoing'`, which never matches (`open`/`full`/`completed`), so abandoned rides were never reaped — more important now that broadcasts no longer self-terminate. **Fixed (server):** query `rideStatus in ['open','full']` older than the cutoff, and the cleanup now also marks the ride `completed` + clears the driver's `activeRideId`/`isAvailable` (in addition to ending the YouTube broadcast + MediaMTX path).

## 🧹 Architecture smells (not addressed — would be larger refactors)

- **S1** — Watch WebSocket is opened **directly inside `RideTrackingBloc`** instead of via the data source (duplicates the driver-socket logic). Consider moving behind `IRideManagementRepository`.
- **S2** — RTMP camera is driven from `ActiveRidePage` (streaming state split between page `_isRtmpStreaming` and bloc `isStreaming`).
- **S3** — `requestStreamUrls` is called twice on a fresh start (dispatch + active ride). Harmless (idempotent server) but redundant.
- **S4** — `recalculateStopOrder` reads `appConfig`/`rideStudents` non-transactionally inside a `runTransaction` (acknowledged in comments).
</content>
