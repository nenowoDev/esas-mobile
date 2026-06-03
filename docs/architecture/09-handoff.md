# 9 — Handoff / Follow-ups (start here when resuming)

Last updated: 2026-06-13. This is the "pick-up-where-we-left-off" page: where everything lives, what still needs an external action (deploys/console settings), and the open follow-ups.

## Repos & local paths (this Windows machine)

| Part | Path | Stack | Verify command |
|------|------|-------|----------------|
| Mobile app | `X:\CodingProjects\FYP\esas_mobile` | Flutter · flutter_bloc · get_it | `flutter analyze lib` |
| VPS server | `X:\CodingProjects\FYP\esas_server` | Node · Fastify · `ws` · firebase-admin | `node --check src/<file>.js` |
| Web admin | `X:\CodingProjects\FYP\esas-web` | Vue 3 · Pinia · Vuetify | `npm run typecheck` |
| Architecture docs | `esas_mobile/docs/architecture` | Markdown + Mermaid | — |
| DB schema (source of truth) | `esas_mobile/docs/schemev2.md` | — | — |

- Flutter SDK isn't on PATH — use `X:\ProgramFilesX\flutter_windows_3.38.9-stable\flutter\bin\flutter.bat`.
- **Git is done manually by the user** — do not auto-commit or open PRs unless asked.
- System architecture (all three tiers + live tracking/video flow): see [08-system-overview.md](08-system-overview.md).

## ⚠️ Pending actions that need a deploy / console (not code)

1. **Rebuild/restart the server Docker container** to deploy the recent `esas_server` changes:
   - `enableAutoStop: false` (single VOD across camera pauses) — **applies to NEW broadcasts only**.
   - Driver-reconnect window raised to **20 min** (`location-room-manager.js`).
   - `batchSaveLocationLogs` continues `segmentIndex` from the existing max (`firebase.js`).
   - `startup-recovery.js` status query fix (reaps stale `open`/`full` rides).
   - `guardianId → guardianIds` in `isGuardianInRide` + the Firestore rule (user reported done — verify after deploy).
2. **Google Maps key**: enable the **Distance Matrix API** on `ApiKeys.googleMapsPlacesKey` for road-accurate booking distance (otherwise the haversine fallback is used).
3. **App config**: set `appConfig/default.pricePerKm` (number) — fares are `distanceInKm × pricePerKm` (fallback `kDefaultPricePerKm = 1.5`). Ensure `appConfig.schoolLocation` is a real coordinate distinct from saved home coords.
4. **Admin web live tracking**: the admin's `users/{uid}.role` must be `admin` (server WS bypass). A live frame only arrives while a driver is actively pushing GPS.
5. **Firestore rules** must allow: parent `create` + read-own on `/complaints` (present); admin `create` on `/students` (needed by the new student-import feature).

## ✅ What was done recently (high level)

Full running log in [07-known-bugs.md](07-known-bugs.md). Highlights this stretch:
- **Streaming/WS/RTMP**: WS port-0 + auth (query-param) fixed; `rtmpUrl` reaches state; camera lifecycle; driver camera back/front switch; active-ride top-bar overflow.
- **Booking**: real distance×price fare; school location cached + concurrent fetch; parallel driver checks; haversine fallback.
- **History**: dual-format location logs; catch-up batching; **driver filter fixed** (client-side, no composite index); nicer history card; removed to/from-school filter.
- **Profile**: `savedHomeAddress` loads into the form (parent-only section); **driver vehicle editing**; `currentLocation` deprecated.
- **Dashboard**: blue+yellow redesign, live driver active-ride card, stat cards; teacher hides Children Link.
- **Complaints**: file from ride card / detail / dashboard picker; **My Complaints list view** (parent-only).
- **Web admin**: Feeds shows live + VODs; polyline sorted by timestamp; **student import** (CSV/TSV/Markdown → Firestore) on Guardian Links; ride-detail drawer reverted to fullscreen (a contained modal had collapsed the map height).
- **Server**: YouTube auto-stop off; 20-min reconnect; continuous `segmentIndex`; startup-recovery fix.

## 🔜 Open follow-ups (not done — decisions/optional)

- **Active-ride stop buttons (UX)**: disable "Confirm All Pickups/Departures" while any "Cash Due" remains (hint: "Settle cash payments first") so the driver taps each red row to pay, then Confirm once. Proposed, not implemented. The payment *checks* are already correct.
- **Word docs (SRS/SDD/STD)**: paused mid-update. Working copies + a `outline.py` extractor are in `X:\UTM\Sem6\PSM1\PSM1-doc\Final\_work\`. `SRS_updated.docx` already has version **1.0.4** + new **UC026: Link Student** (guardian linking). The **originals are untouched** (`02 SRS.doc`, `03 SDD.docx`, `04 STD.docx`). Still TODO: ToC row + module-table row for UC026, SDD/STD updates, and diagram notes (the user revises diagrams themselves — leave instructive notes/comments only). Word COM (`New-Object -ComObject Word.Application`) is the reliable editor on this machine; the skill's `soffice.py`/`unpack.py` needed `pip install defusedxml lxml` and a Word-based `.doc→.docx` conversion.
- **Dashboard (guardian live cards)**: showing a parent/teacher their children's *active* rides in real time needs a new `collectionGroup('rideStudents')` stream — not built (driver card uses auth state, no query).
- **Dead code to optionally remove**: `User.currentLocation` (deprecated end-to-end), `cleanup_empty_active_ride` use case (unused), `DashboardCheckActiveRideRouting` already removed.

## Conventions / gotchas
- `rideStatus` vocabulary is `pending | open | full | completed` everywhere (no `ongoing`).
- The guardian list field is **`guardianIds`** (plural) — was the canonical mismatch.
- `locationLogs` are **segmented** (`{segmentIndex, entries[], count, createdAt}`, `timestamp` = ms epoch); readers flatten then sort by `timestamp` (mobile `flattenSegments`, web `ride.store.loadLocationLogs`). A legacy flat shape exists only for the optional `firebaseOnly` mode.
- Driver history & complaints queries are **single-equality + client-side sort/filter** on purpose (no composite indexes required).
</content>
