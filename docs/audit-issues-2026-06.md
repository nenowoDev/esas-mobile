# Audit Issues — Reverse-Engineering Pass (2026-06)

Issues surfaced while documenting the SRS/SDD against the **actual** implementation
(mobile + `esas-web` + server) in June 2026. Complements
[`architecture/07-known-bugs.md`](architecture/07-known-bugs.md) (earlier passes);
overlaps are cross-referenced, not repeated.

Legend: ✅ fixed this pass · 🔴 open/broken · 🟠 risky · 🟡 minor · 📝 doc/spec gap · ✔️ by-design (clarified).

---

## A. Web (esas-web) display bugs — schema field mismatches (✅ fixed this pass)

All five came from the web trusting `schemev2.md` over the real Firestore wire
format the mobile app writes. All verified by `vue-tsc` after fixing.

| # | Issue | Effect (before) | Location | Status |
|---|-------|-----------------|----------|--------|
| A1 | RouteStop read singular `studentId` | Manifest student names rendered `undefined`; bad `:key` | `types/ride.types.ts`, `stores/ride.store.ts`, `RideManifest.vue` | ✅ → `studentIds[]` |
| A2 | RideStudent read singular `guardianId` | Guardian deep-link buttons never rendered (3 places) | `ride.types.ts`, `ride.store.ts`, `RideStudentsPanel.vue`, `RidesPage.vue`, `RideDetailDrawer.vue` | ✅ → `guardianIds[]` |
| A3 | GuardianLink read `parentSnapshot` | Guardian name blank on Guardian Links page | `types/student.types.ts`, `stores/student.store.ts` | ✅ → real key `guardianSnapshot` |
| A4 | DriverSnapshot read flat vehicle fields | Vehicle plate/model/colour/seats blank across 5 files | `types/firestore.types.ts` + Dashboard/Complaints/Feeds/Rides/RideDetailDrawer | ✅ → nested `vehicleInfo` |
| A5 | `pickupAddress`/`dropOffAddress`/`distanceInKm` never read | Relevant route info dropped from passenger panel | `ride.types.ts`, `ride.store.ts`, `RideStudentsPanel.vue` | ✅ surfaced in UI |

> Note: these are the **web read side**. The mobile **write side** was already
> correct (see 07-known-bugs B8). The root cause is the stale schema doc — see §B.

---

## B. Schema discrepancies — `schemev2.md` vs real wire format (✅ reconciled 2026-06-12)

`schemev2.md` is nominally the source of truth, but the mobile data models wrote
these differently. **Resolved 2026-06-12:** `schemev2.md` was reconciled to the
real wire format (verified against the mobile models) and now mirrors SDD §3. The
table below records what was wrong before the fix.

| # | Field / doc | `schemev2.md` says | Actual wire (mobile model) |
|---|-------------|--------------------|----------------------------|
| B1 | GuardianLink parent snapshot | `parentSnapshot` | **`guardianSnapshot`** (`guardian_link_model.dart`) |
| B2 | DriverSnapshot vehicle | flat `vehicleNo/model/color/seatCapacity` | **nested `vehicleInfo {…}`** (`driver_snapshot_model.dart`) |
| B3 | RouteStop students | (single) | **`studentIds: List<String>`** + `stopTarget` (`route_stop_model.dart`) |
| B4 | RideStudent guardians | — | **`guardianIds: List<String>`** (`ride_student_model.dart`) |
| B5 | RideStudent extra | — | `pickupAddress`, `dropOffAddress`, `distanceInKm` |
| B6 | RideStudent payment | `{amount, status, paymentTime}` | written as **`{amount, status}` only** (no `paymentTime` until `confirmPayment`) |
| B7 | Ride doc extra fields | — | `passengerCount`, `hlsUrl`, `rideStartedAt`, `broadcastId` (written by start/accept/complete) |

---

## C. Behavioural inconsistencies / open items (🔴/🟠/🟡)

| # | Issue | Detail | Location | Severity |
|---|-------|--------|----------|----------|
| C1 | ✅ OAuth onboarding signal mismatch | `AuthBloc._onGoogleSignInRequested` branched to onboarding only if the failure message contained `"missing profile document"`, but `signInWithGoogle` **returned** a provisional `UserModel` when the profile doc was missing. **Fixed 2026-06-11:** `signInWithGoogle` now throws `FirebaseAuthException('missing profile document')` so the bloc reliably emits `AuthOAuthOnboardingRequired`. **Update 2026-06-12:** the throw alone wasn't enough — the always-on profile stream raced/clobbered that state, and the onboarding page was a stub. Both fixed (see 07-known-bugs #31–32). | `auth_remote_data_source.dart`, `auth_bloc.dart`, `oauth_onboarding_page.dart` | ✅ |
| C2 | No client-side admin gate (web) — **low severity** | Any authenticated Firebase user passes `router.beforeEach`. **However, Firestore Rules DO enforce admin** (`isAdmin()` → `users/{uid}.role == "admin"`; ride/pricing writes are rule-gated), so a non-admin is rule-denied (sees an empty shell), not breached. Optional defense-in-depth/UX: load `/users/{uid}` on login and bounce `role != 'admin'`. **Awaiting decision.** | `esas-web/plugins/router.ts`; `docs/firebaserules.md` | 🟡 |
| C9 | Firestore rule `isGuardianOfStudent` uses singular `guardianId` | `docs/firebaserules.md` line ~107 reads `rideStudents/{studentId}.data.guardianId == request.auth.uid`, but the real field is plural **`guardianIds`** (array). If the deployed rules match this doc, guardians fail this check (can't read their own rideStudents/logs via this path). Verify deployed rules; change to `request.auth.uid in …guardianIds`. Same field-name class as §A/§B. | `docs/firebaserules.md` (+ deployed rules) | 🔴 (verify) |
| C3 | ✔️ Ride not auto-marked `full` at last seat (booking) | **Resolved as by-design (2026-06-11):** bookings create *pending* requests; the driver may still reject some, so the ride must NOT be `full` based on pending bookings. Fullness is correctly driven by the driver **accept** (`acceptRideStudent` flips `full` at capacity), while Branch B still prevents over-booking beyond `seatCapacity`. No code change. | `booking_wizard_remote_data_source.dart` | ✔️ |
| C4 | Dead code: single-student pickup/dropoff | `markStudentPickedUp` / `markStudentDroppedOff` exist but are bypassed — stop completion goes through the bulk transactional `completeRouteStop`. **Deferred:** they form a full clean-arch slice **registered in DI** (`ride_management_injection.dart`); removal touches ~7 files for no behavioural gain. Leave as a separate refactor. | `ride_management_remote_data_source.dart` | 🧹 (deferred) |
| C5 | ✅ Address propagation needed approval + re-save | Saving a home address only propagated to **approved** links at save time. **Fixed 2026-06-11:** the web admin `approveLink` now copies the parent's current `savedHomeAddress` into the link + the student's `availableAddresses` on approval, closing the saved-before-approval gap. | `profile_remote_data_source.dart`, `esas-web/stores/student.store.ts` | ✅ |
| C6 | `isAvailable` has two writers | Set false both manually (UC06 toggle off) and automatically by `completeRide`. Keep the SDD state machine explicit about both. | `dashboard_…`, `ride_management_…` | 🟡 |
| C7 | ✅ School address label hardcoded | Route step (and the school-side `rideStudent.pickup/dropOffAddress` written to Firestore + shown in the web panel) used the literal `"School Location HQ"`. **Fixed 2026-06-11:** added `GetSchoolAddress` (reads `appConfig.schoolAddress`), cached in the booking state and used in place of the literal (fallback `"School"`). | `booking_wizard_bloc.dart` (+ usecase/repo/datasource/DI) | ✅ |
| C8 | ✅ Forgot-password had no UI | Backend was fully wired but `login_page.dart` had **no "Forgot password?" link**. **Fixed 2026-06-11:** added the link + an email dialog → `AuthForgotPasswordRequested` → success snackbar. UC29 now usable. | `login_page.dart` | ✅ |

---

## D. By-design clarifications (✔️ not bugs — documented for the SRS/SDD)

- **D1 — Cash payment, driver-confirmed.** Fares are cash; the app only *displays* the fare and writes `payment.status = pending` at booking. The **driver** confirms cash during the ride → `paid` (UC09). (Renamed/clarified UC: passenger **Cancelled** covers non-payment OR absence OR other reasons.)
- **D2 — Two ride-completion owners.** `completeRouteStop` never changes `rideStatus`; `completeRide` is the sole owner of `→ completed`.
- **D3 — Privacy/censoring.** Guardians watching a pooled ride see only their own student's stops; co-passengers are censored (`kCensorOtherStudents`).
- **D4 — Pricing is append-only / non-retroactive.** `priceSettings` is a history; the active rate is the newest by `startDate`; past rides keep their booked fare.
- **D5 — Telemetry: WS-first with Firestore fallback.** Live GPS goes over WebSocket; the ride doc `currentLocation` is heartbeated every 30 s; on socket failure the buffer is flushed to `locationLogs` as ~10 000-point segments. WS close codes `4403/4404/4409` are terminal (no reconnect).

---

## Cross-references
- Earlier fixed bugs & smells: [`architecture/07-known-bugs.md`](architecture/07-known-bugs.md).
- Per-feature "Notes" with full context: `…/PSM1-doc/Final/SRS/UCD/Feature*_Detailed.md` (§5 of each).
- These issues feed the SDD data-schema (§B) and interaction/state sections (§C, §D).
