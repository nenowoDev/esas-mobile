# Firestore Database Schema & Model Mapping Blueprint

This document defines the complete structural mapping between the clean domain entities and their respective Firestore database representation for the ride-pooling system. It details paths, fields, data type conversions, and sub-collection configurations.

> **Reconciled to the real wire format (2026-06-12).** All field names/shapes below
> were verified against the mobile data models (the write side / source of truth):
> `guardian_link_model.dart`, `driver_snapshot_model.dart`, `ride_model.dart`,
> `ride_student_model.dart`, `route_stop_model.dart`, and the ride-management data
> source. Closes audit `docs/audit-issues-2026-06.md` §B (B1 `guardianSnapshot`,
> B2 nested `vehicleInfo`, B3 `studentIds[]`, B4 `guardianIds[]`, B5 ride-student
> address fields, B6 `payment.paymentTime` write semantics, B7 ride
> `passengerCount`/`hlsUrl`/`rideStartedAt`/`broadcastId`). This file now mirrors
> SDD §3 (data schema).

---

## 🏢 1. Core Global Configuration & Matrix

### 1.1 Application Configuration
* **Database Path:** `/appConfig/default` *(Single global document)*
* **Domain Entity:** `AppConfig`
* **Data Layer Blueprint:**
  * `schoolName`: `String`
  * `schoolLocation`: `GeoPoint` *(Converts to/from domain `Location`)*
  * `schoolAddress`: `String`
  * `updatedAt`: `Timestamp` *(Converts to/from domain `DateTime`)*
  * `updatedBy`: `String` *(Admin User ID)*

### 1.2 Global Pricing Settings Matrix
* **Database Path:** `/priceSettings/{priceSettingsId}` *(Tracked historically over time)*
* **Domain Entity:** `PriceSettings`
* **Data Layer Blueprint:**
  * `basePrice`: `double` *(Stored as number)*
  * `priceMultiplier`: `double` *(Stored as number)*
  * `startDate`: `Timestamp` *(Converts to/from domain `DateTime`)*
  * `responsibleAdmin`: `String` *(Admin User ID)*
  * `adminSnapshot`: `Map<String, dynamic>`

---

## 👥 2. User Accounts Profile Structure

### 2.1 User Document
* **Database Path:** `/users/{uid}`
* **Domain Entity:** `User`
* **Data Layer Blueprint:**
  * `role`: `String` *(Value matches enum names: `"admin"`, `"driver"`, `"guardian"`)*
  * `guardianRole`: `String?` *(Nullable; matches enum names: `"parent"`, `"teacher"`)*
  * `status`: `String` *(Value matches enum names: `"pending"`, `"approved"`, `"suspended"`)*
  * `displayName`: `String`
  * `email`: `String`
  * `phone`: `String`
  * `createdAt`: `Timestamp` *(Converts to/from domain `DateTime`)*
  * `isAvailable`: `bool?` *(Nullable; populated strictly for drivers)*
  * `activeRideId`: `String?` *(Nullable concurrency lock pointer to active `/rides/{id}`)*
  * `currentLocation`: `GeoPoint?` *(⚠️ **Deprecated / unused** — retained on the entity for backward compatibility but no longer written or read by any current flow. Live driver position lives on `/rides/{id}.currentLocation`, not here.)*
  * `savedHomeAddress`: `Map<String, dynamic>?` *(Nullable; the parent's saved home pickup/drop-off address. Populated strictly for parents. Maps to domain `AddressProfile`. This replaces `currentLocation` for the profile feature.)*
    * `id`: `String` *(`home_{parentId}`)*
    * `parentId`: `String`
    * `label`: `String` *(Defaults to the guardian's own name in possessive form — e.g. `"Abdul's Address"` — when first saved on the profile page; user-editable. A school pick auto-labels `"School Address"`.)*
    * `fullAddress`: `String`
    * `location`: `GeoPoint` *(Converts to/from domain `Location`)*
  * `vehicleInfo`: `Map<String, dynamic>?` *(Nullable map matching domain `VehicleInfo` structure)*
    * `vehicleNo`: `String`
    * `model`: `String`
    * `color`: `String`
    * `seatCapacity`: `int`

---

## 🏫 3. Student Registration & Multi-Family Relationships

### 3.1 Student Root Document
* **Database Path:** `/students/{studentId}`
* **Domain Entity:** `Student`
* **Data Layer Blueprint:**
  * `studentCode`: `String` *(Unique alphanumeric text identifier)*
  * `name`: `String`
  * `class`: `String` *(Maps to domain field `studentClass` to bypass Dart keyword conflicts)*
  * `activeRideId`: `String?` *(Nullable booking concurrency lock pointing to active `/rides/{id}`)*
  * `createdAt`: `Timestamp` *(Converts to/from domain `DateTime`)*
  * `createdBy`: `String` *(User UID who initialized the student)*
  * `availableAddresses`: `Array<Map<String, dynamic>>` *(Consolidated denormalized multi-family fast-view cache array)*
    * Each item inside the array maps to an **`AddressProfile`**:
      * `id`: `String` *(Uniquely prefixed with parent UID: e.g., `${parentId}_home`)*
      * `label`: `String` *(e.g., `"Mom's House"`, `"Dad's Condo"`)*
      * `fullAddress`: `String`
      * `location`: `GeoPoint` *(Converts to/from domain `Location`)*

### 3.2 Guardian Verification Contract (Sub-Collection)
* **Database Path:** `/students/{studentId}/guardianLinks/{parentId}`
* **Domain Entity:** `GuardianLink`
* **Data Layer Blueprint:**
  * Document ID matches the requesting parent account UID exactly.
  * `parentId`: `String` *(For subcollection matching)
  * `status`: `String` *(Value matches enum names: `"pending"`, `"approved"`, `"rejected"` )*
  * `requestedAt`: `Timestamp` *(Converts to/from domain `DateTime`)*
  * `approvedAt`: `Timestamp?` *(Nullable; timestamp set upon admin validation)*
  * `approvedBy`: `String?` *(Nullable; Admin UID)*
  * `guardianSnapshot`: `Map<String, dynamic>` *(⚠️ **Wire key is `guardianSnapshot`**, even though the domain field is `parentSnapshot` — `GuardianLinkModel.toFirestore` writes `guardianSnapshot` and `fromFirestore` reads it. Maps to domain `ParentSnapshot`. Web reads the same key.)*
    * `name`: `String`
  * `studentSnapshot`: `Map<String, dynamic>` *(Maps to domain `StudentSnapshot`)*
    * `name`: `String`
    * `studentCode`: `String`
  * `addresses`: `Array<Map<String, dynamic>>` *(Source of truth array containing locations owned strictly by this parent)*
    * Each item inside maps to an **`AddressProfile`**:
      * `id`: `String` 
      * `parentId` : `String` *{refer to parent's id's address} 
      * `label`: `String`
      * `fullAddress`: `String`
      * `location`: `GeoPoint`

---

## 🚗 4. Real-Time Pooled Ride Transactions

### 4.1 Ride Root Document
* **Database Path:** `/rides/{rideId}`
* **Domain Entity:** `Ride`
* **Data Layer Blueprint:**
  * `driverId`: `String`
  * `rideStatus`: `String` *(Value matches enum names: `"pending"`, `"open"`, `"full"`, `"completed"`)*
  * `currentLocation`: `GeoPoint` *(Live transaction location feed coordinates)*
  * `currentHeading`: `double` *(Stored as number)*
  * `youtubeUrl`: `String?` *(Nullable; watchable broadcast URL — written by `startRide` from the VPS `watchableUrl`)*
  * `hlsUrl`: `String?` *(Nullable; HLS playback URL from the VPS — written by `startRide`; the active-ride bloc falls back to `youtubeUrl` when absent)*
  * `passengerCount`: `int` *(Number of **accepted** passengers; incremented by `acceptRideStudent`; drives the `full` status flip at `seatCapacity`)*
  * `rideStartedAt`: `Timestamp?` *(Nullable; `serverTimestamp()` set by `startRide` when the driver opens the ride)*
  * `broadcastId`: `String?` *(Nullable; stream/broadcast identifier from the VPS lifecycle; read back by `stopStream` on ride completion)*
  * `createdAt`: `Timestamp` *(Converts to/from domain `DateTime`)*
  * `endedAt`: `Timestamp?` *(Nullable; tracking termination timestamp)*
  * `driverSnapshot`: `Map<String, dynamic>` *(Maps to domain `DriverSnapshot` to freeze historical information)*
    * `displayName`: `String`
    * `email`: `String`
    * `phone`: `String`
    * `vehicleInfo`: `Map<String, dynamic>` *(⚠️ **Nested** — `DriverSnapshotModel` reads/writes a nested `vehicleInfo` map, NOT flat fields. Web reads `driverSnapshot.vehicleInfo.*`.)*
      * `vehicleNo`: `String`
      * `model`: `String`
      * `color`: `String`
      * `seatCapacity`: `int`
  * `stopOrder`: `Array<Map<String, dynamic>>` *(Ordered sequence itinerary array calculated for pooling navigation)*
    * Each item maps to an embedded **`RouteStop`**:
      * `studentIds`: `List<String>`
      * `type`: `String` *(Value matches enum names: `"pickup"`, `"dropoff"`)*
      * `addressLabel`: `String` *(Derived from target `AddressProfile.label`)*
      * `location`: `GeoPoint`
      * `sequenceOrder`: `int` *(Zero-based sequential positioning indicator: `0`, `1`, `2`, ...)*
      * `plannedArrivalTime`: `Timestamp` *(Converts to/from domain `DateTime`)*
      * `tripType ` : `String` *(Value matches enum names: `"toSchool"`,`"fromSchool"`)*
      * `stopTarget ` : `String` *(Value matches enum names: `"home"`,`"school"`)*
      * `completedAt`: `Timestamp?` *(Nullable; populated when driver triggers step completion)*

### 4.2 Pooled Passengers Manifest (Sub-Collection)
* **Database Path:** `/rides/{rideId}/rideStudents/{studentId}`
* **Domain Entity:** `RideStudent`
* **Data Layer Blueprint:**
  * Document ID matches the specific pooled passenger `studentId` exactly.
  * `guardianIds`: `Array<String>` *(Required validation reference for parent security-rule scopes. **Field name is plural `guardianIds`** — written by the booking flow and read by mobile, server `isGuardianInRide`, and web.)*
  * `studentStatus`: `String` *(Value matches enum names: `"pending"`,`"rejected"`,`"accepted"`, `"pickedUp"`, `"droppedOff"`, `"cancelled"`)*
  * `otpCode`: `String` *(Six-digit transaction authorization key code)*
  * `etaToStudent`: `Timestamp?` *(Nullable dynamic calculation value)*
  * `pickupLocation`: `GeoPoint`
  * `dropOffLocation`: `GeoPoint`
  * `pickupAddress`: `String`
  * `dropOffAddress`: `String`
  * `distanceInKm` : `double`
  * `pickupTime`: `Timestamp?` *(Nullable execution record timestamp)*
  * `dropOffTime`: `Timestamp?` *(Nullable execution record timestamp)*
  * `tripType ` : `String` *(Value matches enum names: `"toSchool"`,`"fromSchool"`)*
  * `studentSnapshot`: `Map<String, dynamic>` *(Maps to domain `StudentSnapshot`)*
    * `name`: `String`
    * `studentCode`: `String`
  * `payment`: `Map<String, dynamic>` *(Maps to domain `RidePayment` structure)*
    * `amount`: `double`
    * `status`: `String` *(Value matches enum names: `"pending"`, `"paid"`)*
    * `paymentTime`: `Timestamp?` *(⚠️ **Not written at booking.** `RideStudentModel.toFirestore` writes only `{amount, status}`; `paymentTime` is added later by the driver's **`confirmPayment`** (UC09) when cash is collected. `fromFirestore` reads it as nullable.)*

### 4.3 Real-Time Telemetry Feed Vectors (Sub-Collection)
* **Database Path:** `/rides/{rideId}/locationLogs/{segmentId}`
* **Domain Entity:** `LocationLogEntry` (carried inside `LocationSegmentModel`)

> ⚠️ **Two distinct representations exist** — do not confuse them:
> 1. the **WebSocket wire frame** (transient, sent live, *never* stored), and
> 2. the **persisted segment document** (what is actually written to Firestore).

#### (a) WebSocket wire frame — TRANSIENT (not stored)
Sent by the driver app over `wss://…/location/driver/{rideId}` and relayed to
watchers over `wss://…/location/watch/{rideId}`. JSON shape:
```json
{ "type": "location", "lat": <double>, "lng": <double>, "heading": <double>, "speed": <double>, "timestamp": <int ms since epoch> }
```
The VPS buffers these frames in memory per ride; they are only persisted (as (b)
below) when the ride ends. On WS failure the mobile app flushes its buffer to the
same (b) segment format.

#### (b) Persisted segment document — STORED in Firestore
Written in batches by the VPS on ride end (`batchSaveLocationLogs`) and by the
mobile WS-failure flush. Each document holds an array of up to ~10,000 points:
* `segmentIndex`: `int` *(0-based ordering key; read with `orderBy('segmentIndex')`)*
* `entries`: `Array<Map<String, dynamic>>` *(each point)*
  * `lat`: `double`
  * `lng`: `double`
  * `heading`: `double`
  * `speed`: `double`
  * `timestamp`: `int` *(milliseconds since epoch — NOT a Firestore Timestamp)*
* `count`: `int` *(number of entries in this segment)*
* `createdAt`: `Timestamp`

Readers stitch all segments in `segmentIndex` order, then sort points by
`timestamp` (mobile `LocationSegmentModel.flattenSegments`; web
`ride.store.loadLocationLogs`).

> **Legacy flat format** *(only written when the mobile app runs in the optional
> `firebaseOnly` mode — one document per point)*: `{ location: GeoPoint, heading: double, speed: double, logTimestamp: Timestamp }`. The segmented format (b) is the
> canonical/default; readers tolerate both.

---

## ⚠️ 5. Audits & Safety Incidents Register

### 5.1 Complaint Document
* **Database Path:** `/complaints/{complaintId}`
* **Domain Entity:** `Complaint`
* **Data Layer Blueprint:**
  * `parentId`: `String`
  * `driverId`: `String`
  * `rideId`: `String`
  * `subject`: `String`
  * `description`: `String`
  * `status`: `String` *(Value matches enum names: `"open"`, `"resolved"`)*
  * `createdAt`: `Timestamp` *(Converts to/from domain `DateTime`)*
  * `parentSnapshot`: `Map<String, dynamic>` *(Maps to domain `ParentSnapshot`)*
    * `name`: `String`
  * `driverSnapshot`: `Map<String, dynamic>` *(Maps to domain `DriverSnapshot` — same nested shape as the ride `driverSnapshot`)*
    * `displayName`: `String`
    * `email`: `String`
    * `phone`: `String`
    * `vehicleInfo`: `Map<String, dynamic>` *(⚠️ **Nested** map, not flat fields)*
      * `vehicleNo`: `String`
      * `model`: `String`
      * `color`: `String`
      * `seatCapacity`: `int`