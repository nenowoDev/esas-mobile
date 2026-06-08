# TODO — ESAS

_Last reconciled: 2026-06-12._ Living list of what's **still open**. The full
history of fixes lives in [`architecture/07-known-bugs.md`](architecture/07-known-bugs.md);
the cross-tier issue register is [`audit-issues-2026-06.md`](audit-issues-2026-06.md);
the resume-here page is [`architecture/09-handoff.md`](architecture/09-handoff.md).

---

## 1. Pending external actions (deploy / console — not code)

- [ ] **Register the Android SHA-1 in Firebase** (project `esas-49934`, app
      `com.example.esas_mobile`) so Google sign-in works — `google-services.json`
      currently has no `client_type:1` Android OAuth client. Debug SHA-1:
      `BA:9A:C6:6E:13:47:F3:4D:47:A1:FD:7A:C8:42:1A:6C:E3:3D:12:4B` (+ SHA-256).
      Add fingerprint → re-download `google-services.json` → rebuild. Also enable
      Google as a sign-in provider. Code side (serverClientId) is already wired.
      Add the release/Play-signing SHA-1 too before publishing.

- [ ] **Redeploy the server Docker container** to ship the landed `esas_server` changes:
      `enableAutoStop: false` (single VOD), 20-min driver-reconnect window,
      continuous `segmentIndex`, `startup-recovery` status fix.
- [ ] **Verify deployed Firestore rules** match `firebaserules.md` — esp.
      `isGuardianInRide` / `isGuardianOfStudent` using plural **`guardianIds`**
      (the doc + server are corrected; confirm the live rules). (audit C9 / handoff)
- [ ] **Enable the Distance Matrix API** on the Google Maps key for road-accurate
      booking distance (else the haversine fallback is used).
- [ ] **Set `appConfig/default.pricePerKm`** (number) — fares are `distanceInKm × pricePerKm`
      (fallback `1.5`). Ensure `appConfig.schoolLocation` is distinct from saved home coords.

## 2. Open bugs (code)

- [ ] **Cancelled student still appears for drop-off** in the driver manifest.
- [ ] **Pending (unapproved) driver can still access** driver flows — tighten the gate.

## 3. Deferred cleanups / refactors (no behaviour change)

- [ ] **Dead code: `markStudentPickedUp` / `markStudentDroppedOff`** — bypassed by the
      bulk `completeRouteStop`; full DI-wired slice (~7 files). (audit C4 / D3)
- [ ] **Dead code: `User.currentLocation`** (deprecated end-to-end) and the unused
      `cleanup_empty_active_ride` use case.
- [ ] **Abstract the driver Google Map** out of `active_ride_page.dart`. (smell S2)
- [ ] **Move the watch WebSocket** out of `RideTrackingBloc` behind the repository. (smell S1)

## 4. Nice to have

- [ ] **ETA in the booking wizard.**

## 5. Documentation (thesis / SRS-SDD-STD)

- [ ] Finish the paused Word-doc updates in `…/PSM1-doc/Final/_work/`:
      ToC + module-table rows for **UC026 (Link Student)**, SDD/STD updates, and
      diagram notes (user revises diagrams; leave instructive comments only).
      Originals untouched. (handoff §🔜)
