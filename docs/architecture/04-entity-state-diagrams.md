# 4 — Entity / Enum State Diagrams

Lifecycle of the persisted domain entities. Transitions show the **mobile action** (and data-source method) that performs each write. Some transitions are owned by the server/admin (noted).

Enum definitions live in [`ride.dart`](../../lib/shared/domain/entities/ride.dart), [`user.dart`](../../lib/shared/domain/entities/user.dart), [`guardian_link.dart`](../../lib/shared/domain/entities/guardian_link.dart).

## Ride — `RideStatus`
`pending → open → full → completed`

```mermaid
stateDiagram-v2
    [*] --> pending: booking creates ride (requestRideSeat)
    pending --> open: driver Start Ride\n(startRide → rideStatus=open)
    open --> full: accept fills seats\n(acceptRideStudent, count >= capacity)
    full --> completed: Complete Ride (completeRide)
    open --> completed: Complete Ride (completeRide)
    completed --> [*]
```
- "Ongoing" = `open` OR `full` (used everywhere to decide live vs historical).
- `completeRide` also sets `endedAt`, clears driver `activeRideId`, sets driver `isAvailable=false`, and (fire-and-forget) stops WS + VPS stream.

## RideStudent — `StudentRideStatus`
`pending → accepted/rejected → pickedUp → droppedOff` (+ `cancelled`)

```mermaid
stateDiagram-v2
    [*] --> pending: booking (requestRideSeat)
    pending --> accepted: acceptRideStudent
    pending --> rejected: rejectRideStudent
    accepted --> pickedUp: completeRouteStop(pickup) / markStudentPickedUp
    accepted --> cancelled: cancelRideStudent (mid-ride absence)
    pickedUp --> droppedOff: completeRouteStop(dropoff) / markStudentDroppedOff
    rejected --> [*]
    cancelled --> [*]
    droppedOff --> [*]
```
- `accept` also sets the student doc's `activeRideId`; `droppedOff`/`cancelled` clear it.
- Accepting can flip the parent ride to `full`.

## Payment — `PaymentStatus`
```mermaid
stateDiagram-v2
    [*] --> pending: booking
    pending --> paid: confirmPayment (driver confirms cash at home stop)
    paid --> [*]
```
Payment is gated at the "home" stop: the driver cannot complete a home pickup/dropoff for a student until `paid` (enforced in `ActiveRidePage._handleConfirmStop`).

## GuardianLink — `LinkStatus`
```mermaid
stateDiagram-v2
    [*] --> pending: parent requests link (requestGuardianLink)
    pending --> approved: approved (server/admin/student side)
    pending --> rejected: rejected (server/admin side)
    approved --> [*]: removeGuardianLink (doc deleted)
    pending --> [*]: removeGuardianLink (doc deleted)
    rejected --> [*]: removeGuardianLink (doc deleted)
```
Mobile only ever creates `pending` and deletes; approval/rejection is decided outside the mobile app.

## Complaint — `ComplaintStatus`
```mermaid
stateDiagram-v2
    [*] --> open: parent files complaint (submitComplaint → /complaints/{auto})
    open --> resolved: admin resolves (server/web)
    resolved --> [*]
```
Mobile only ever creates `open` complaints (tied to a specific `rideId` + `driverId`); resolution happens on the admin/web side.

## User — `UserStatus`
```mermaid
stateDiagram-v2
    [*] --> pending: register (driver awaits approval)
    [*] --> approved: register (parent/teacher, or after admin approval)
    pending --> approved: admin approves (server/web)
    approved --> suspended: admin suspends (server/web)
    suspended --> approved: admin reinstates (server/web)
```
- Driver with `pending` is redirected to `/driver-pending`; any `suspended` user to `/suspended`.

## Driver availability — `User.isAvailable`
```mermaid
stateDiagram-v2
    [*] --> offline
    offline --> online: toggle ON (toggleDriverAvailability(true))
    online --> offline: toggle OFF (toggleDriverAvailability(false))
    online --> offline: completeRide (auto-sets isAvailable=false)
```

## RouteStop completion — `RouteStop.completedAt`
```mermaid
stateDiagram-v2
    [*] --> upcoming: built at startRide / recalculateStopOrder (completedAt=null)
    upcoming --> completed: completeRouteStop (completedAt=now)
    completed --> [*]
```
Completed stops are "frozen"; `recalculateStopOrder` only rebuilds the uncompleted tail when a student is added/cancelled mid-ride.
</content>
