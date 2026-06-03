# 6 — Sequence Diagrams (per use case)

Each use case is shown twice: a compact **call-chain** in the `User → (layer)(filename)` notation, then a Mermaid sequence diagram. Layers: **Page → Bloc → UseCase → Repository → DataSource → backend**.

> Two intentional architecture shortcuts to keep in mind (see [bugs](07-known-bugs.md)):
> - `ActiveRidePage` calls the **RTMP camera plugin directly** (not via a bloc/repo).
> - `RideTrackingBloc` opens the **watch WebSocket directly** (not via repository/datasource).

---

## AUTH

### UC: Login with email
```
User → Page(login_page.dart) → Bloc(auth_bloc.dart: AuthLoginRequested)
     → UseCase(login_with_email.dart) → Repo(auth_repository_impl.dart)
     → DataSource(auth_remote_data_source.dart) → FirebaseAuth + Firestore(users/{uid})
```
```mermaid
sequenceDiagram
    actor U as User
    participant P as LoginPage
    participant B as AuthBloc
    participant UC as LoginWithEmail
    participant R as AuthRepositoryImpl
    participant DS as AuthRemoteDataSource
    participant FB as Firebase Auth/Firestore
    U->>P: enter email/password, tap Login
    P->>B: AuthLoginRequested
    B->>UC: call(email, password)
    UC->>R: loginWithEmail()
    R->>DS: loginWithEmail()
    DS->>FB: signInWithEmailAndPassword + load users/{uid}
    FB-->>DS: User
    DS-->>R: User
    R-->>B: Right(User)
    B-->>P: AuthAuthenticated
    Note over B: watchCurrentUser stream also emits → router redirects to /dashboard
```

### UC: Google sign-in (+ onboarding branch)
```
User → Page(login_page.dart) → Bloc(auth_bloc.dart: AuthGoogleSignInRequested)
     → UseCase(sign_in_with_google.dart) → Repo(auth_repository_impl.dart)
     → DataSource(auth_remote_data_source.dart) → Google + FirebaseAuth + Firestore
```
- If Firestore profile doc missing → failure contains `"missing profile document"` → `AuthOAuthOnboardingRequired` → `/oauth-onboarding`.
- Onboarding submit: `AuthCompleteOnboardingRequested → complete_oauth_onboarding.dart → …` writes `users/{uid}`.

### UC: Register / Forgot password / Logout
```
Register: RegisterPage → AuthRegisterRequested → register_with_email.dart → auth_repository_impl → auth_remote_data_source → FirebaseAuth(create) + Firestore(users/{uid})
Forgot:   LoginPage → AuthForgotPasswordRequested → send_password_reset_email.dart → … → FirebaseAuth.sendPasswordResetEmail
Logout:   Dashboard drawer → AuthLogoutRequested → logout.dart → … → FirebaseAuth.signOut (+ driver cleanup)
```

---

## DASHBOARD

### UC: Toggle driver availability (UC06)
```
User → Page(dashboard_page.dart) → Bloc(dashboard_bloc.dart: DashboardToggleAvailabilityRequested)
     → UseCase(toggle_driver_availability.dart) → Repo(dashboard_repository_impl.dart)
     → DataSource(dashboard_remote_data_source.dart) → Firestore(users/{uid}.isAvailable)
```
```mermaid
sequenceDiagram
    actor D as Driver
    participant P as DashboardPage
    participant B as DashboardBloc
    participant UC as ToggleDriverAvailability
    participant R as DashboardRepositoryImpl
    participant DS as DashboardRemoteDataSource
    participant FS as Firestore
    D->>P: flip availability switch
    P->>B: DashboardToggleAvailabilityRequested(isAvailable)
    B->>UC: call(isAvailable)
    UC->>R: toggleDriverAvailability()
    R->>DS: toggleDriverAvailability()
    DS->>FS: update users/{uid}.isAvailable
    FS-->>DS: ok
    DS-->>B: Right(isAvailable)
    B-->>P: DashboardAvailabilityUpdateSuccess
```

---

## GUARDIAN LINKING (UC: link a child)

### UC: Search + request link
```
User → Page(link_student_wizard_page.dart) → Bloc(guardian_linking_bloc.dart: SearchStudentEvent)
     → UseCase(search_student_by_code_usecase.dart) → Repo(guardian_linking_repository_impl.dart)
     → DataSource(guardian_linking_remote_ds.dart) → Firestore(students where studentCode==)

User → Page → Bloc(SubmitLinkRequestEvent) → UseCase(request_guardian_link_usecase.dart)
     → Repo → DataSource → Firestore(students/{id}/guardianLinks/{parentId} status=pending)
```
```mermaid
sequenceDiagram
    actor G as Parent
    participant P as LinkStudentWizardPage
    participant B as GuardianLinkingBloc
    participant UC1 as SearchStudentByCodeUseCase
    participant UC2 as RequestGuardianLinkUseCase
    participant R as GuardianLinkingRepositoryImpl
    participant DS as GuardianLinkingRemoteDS
    participant FS as Firestore
    G->>P: enter code, Search
    P->>B: SearchStudentEvent(code)
    B->>UC1: execute(code)
    UC1->>R: searchStudentByCode()
    R->>DS: searchStudentByCode()
    DS->>FS: query students by code
    FS-->>B: student (success) / failure
    G->>P: confirm link
    P->>B: SubmitLinkRequestEvent(...)
    B->>UC2: execute(...)
    UC2->>R: requestGuardianLink()
    R->>DS: requestGuardianLink()
    DS->>FS: create guardianLink (pending)
```

### UC: View linked children / Remove link
```
View:   LinkedStudentsPage → WatchLinkedStudentsEvent → get_linked_students_stream_usecase.dart → repo → remote_ds → Firestore stream
Remove: LinkedStudentsPage → RemoveLinkEvent → remove_guardian_link_usecase.dart → repo → remote_ds → Firestore delete
```

---

## PROFILE

### UC: Edit profile / Save home address
```
Load:  ProfilePage → LoadUserProfileEvent → get_user_profile_usecase.dart → profile_repository_impl.dart → profile_remote_data_source.dart → Firestore(users/{uid})
Edit:  ProfilePage → UpdateGenericProfileFieldsEvent → update_user_profile_usecase.dart → … → Firestore update
Addr:  ProfilePage(MapPickerDialog → Google Places) → SaveParentHomeAddressEvent → save_home_address_usecase.dart → … → Firestore (user + propagate to guardianLinks/rideStudents)
```

---

## BOOKING WIZARD (UC: Book a pooled ride)

```
User → Page(booking_wizard_page.dart) → Bloc(booking_wizard_bloc.dart)
Step0 BookingWizardStarted     → get_linked_children.dart / get_all_students_roster.dart → booking_wizard_repository_impl.dart → booking_wizard_remote_data_source.dart → Firestore
Step2 BookingAddressSelected   → get_school_location.dart + get_route_distance.dart → repo → google_maps_distance_service.dart → Google Maps
Step3 BookingRouteSelected     → get_available_drivers.dart → repo → remote_ds → Firestore(users where role=driver, isAvailable=true)
Step5 BookingFormSubmitted     → request_ride_seat.dart → repo → remote_ds → Firestore TXN (rides/{id} + rideStudents/{studentId} pending + student.activeRideId)
```
```mermaid
sequenceDiagram
    actor G as Guardian/Teacher
    participant P as BookingWizardPage
    participant B as BookingWizardBloc
    participant UCs as UseCases
    participant R as BookingWizardRepositoryImpl
    participant DS as RemoteDS / DistanceService
    participant EXT as Firestore + Google Maps
    G->>P: open
    P->>B: BookingWizardStarted(isTeacher)
    B->>UCs: getLinkedChildren / getAllStudentsRoster
    UCs->>R: ...
    R->>DS: ...
    DS->>EXT: query students
    EXT-->>B: availableStudents (step chooseStudent)
    G->>B: BookingStudentSelected → chooseAddress
    G->>B: BookingAddressSelected
    B->>UCs: getSchoolLocation + getRouteDistance
    UCs->>DS: distance via Google Maps
    DS->>EXT: directions
    EXT-->>B: distanceInKm (step chooseRoute)
    G->>B: BookingRouteSelected(home/school)
    B->>UCs: getAvailableDrivers
    UCs->>EXT: query available drivers
    EXT-->>B: drivers (step chooseDriver)
    G->>B: BookingDriverSelected → fare → confirmSummary
    G->>B: BookingFormSubmitted
    B->>UCs: requestRideSeat(...)
    UCs->>R: requestRideSeat
    R->>DS: requestRideSeat
    DS->>EXT: TXN create ride + rideStudent (pending)
    EXT-->>B: ok → isSubmissionSuccess
```

---

## RIDE DISPATCH (UC008: Manage ride request, Start ride)

### UC: Accept / Reject a request
```
User → Page(ride_dispatch_page.dart) → Bloc(ride_dispatch_bloc.dart: RideDispatchStudentAccepted/Rejected)
     → UseCase(accept_ride_student.dart / reject_ride_student.dart)
     → Repo(ride_management_repository_impl.dart) → DataSource(ride_management_remote_data_source.dart)
     → Firestore (rideStudents/{id}.studentStatus, ride.passengerCount, ride.rideStatus=full?)
```

### UC: Start ride
```
User → Page(ride_dispatch_page.dart) → Bloc(ride_dispatch_bloc.dart: RideDispatchStartRidePressed)
     → Geolocator(GPS) → UseCase(start_ride.dart) → Repo(ride_management_repository_impl.dart)
     → DataSource(ride_management_remote_data_source.dart):
         (a) requestStreamUrls → VPS HTTP POST /stream/start
         (b) startRide → Firestore(ride.rideStatus=open, stopOrder, youtubeUrl, rideStartedAt)
     → Bloc status=navigating → context.go('/active-ride')
```
```mermaid
sequenceDiagram
    actor D as Driver
    participant P as RideDispatchPage
    participant B as RideDispatchBloc
    participant Geo as Geolocator
    participant UC as StartRide
    participant R as RideManagementRepositoryImpl
    participant DS as RideManagementRemoteDataSource
    participant VPS as VPS /stream/start
    participant FS as Firestore
    D->>P: tap Start Ride
    P->>B: RideDispatchStartRidePressed(driverId)
    B->>Geo: getCurrentPosition()
    Geo-->>B: lat/lng
    B->>UC: call(StartRideParams)
    UC->>R: startRide()
    R->>DS: requestStreamUrls()
    DS->>VPS: POST /stream/start
    VPS-->>DS: {rtmpUrl, watchableUrl, hlsUrl}
    R->>DS: startRide()
    DS->>FS: ride.rideStatus=open + stopOrder + youtubeUrl
    FS-->>B: ok → status=navigating
    B-->>P: go /active-ride
```

---

## ACTIVE RIDE (UC07: Toggle surveillance; ride execution)

### UC: GPS location push (every 5 s) — WebSocket
```
Timer → Bloc(active_ride_bloc.dart: ActiveRideLocationTicked) → UseCase(push_location_log.dart)
     → Repo(ride_management_repository_impl.dart) → DataSource(ride_management_remote_data_source.dart)
     → _pushToWebSocket → VPS WS wss://.../location/driver/{rideId}?token=...
     → (every 30s heartbeat) Firestore ride.currentLocation
```
```mermaid
sequenceDiagram
    participant T as GPS Timer (5s)
    participant B as ActiveRideBloc
    participant UC as PushLocationLog
    participant DS as RideManagementRemoteDataSource
    participant WS as VPS WebSocket
    participant FS as Firestore
    T->>B: ActiveRideLocationTicked(lat,lng,heading,speed)
    B->>UC: call(params)
    UC->>DS: pushLocationLog()
    DS->>WS: send {type:location,...}
    WS-->>DS: {type:saved} (clears buffer)
    DS->>FS: heartbeat ride.currentLocation (every 30s)
```

### UC: Go Live (RTMP) — direct camera call
```
User → Page(active_ride_page.dart: _startRtmpStream)
     → rtmp_broadcaster CameraController.startVideoStreaming(state.rtmpUrl)
     → Bloc(ActiveRideStreamStartPressed) sets isStreaming=true
(rtmpUrl is hydrated in ActiveRideBloc._onStarted via repository.requestStreamUrls — idempotent /stream/start)
```

### UC: Complete a stop / Confirm payment / Cancel / Mid-ride accept
```
Complete stop:   ActiveRidePage → ActiveRideRouteStopCompleted → complete_route_stop.dart → repo → remote_ds → Firestore TXN (stopOrder.completedAt + student pickedUp/droppedOff)
Confirm payment: ActiveRidePage(PaymentConfirmSheet) → ActiveRidePaymentConfirmed → confirm_payment.dart → … → Firestore(payment.status=paid)
Cancel student:  ActiveRidePage → ActiveRideStudentCancelled → cancel_ride_student.dart → … → Firestore; then recalculate_stop_order.dart
Mid-ride accept: ActiveRidePage → ActiveRideIncomingStudentAccepted → accept_ride_student.dart → … → Firestore; then recalculate_stop_order.dart
```

### UC: Complete ride
```
User → Page(active_ride_page.dart) → Bloc(ActiveRideCompleted) → UseCase(complete_ride.dart)
     → Repo → DataSource(completeRide): Firestore(ride.completed + endedAt; user.activeRideId=null, isAvailable=false)
       + fire-and-forget: disconnectLocationSocket(WS) + stopStream(VPS /stream/stop)
     → Bloc status=completed → context.go('/dashboard')
```

---

## RIDE HISTORY (UC: list past/ongoing rides)
```
User → Page(ride_history_list_page.dart) → Bloc(ride_history_bloc.dart: RideHistoryStarted/NextPage/Filter/Refresh)
     → Repo(ride_history_repository_impl.dart) → DataSource(ride_history_remote_data_source.dart)
     → Firestore: driver path = rides where driverId==uid (paged);
                  guardian path = collectionGroup(rideStudents) where guardianIds array-contains uid → batch fetch rides
     → ongoing rides also get a live watchRide() subscription (_RideHistoryRideUpdated)
```

---

## RIDE TRACKING (UC020/UC021 mobile side: watch live or replay)

### UC: Watch ongoing ride (live, WebSocket) + late-join catch-up
```
User → Page(ride_tracking_page.dart) → Bloc(ride_tracking_bloc.dart: RideTrackingStarted)
     → rideRepository.watchActiveRide (ride_management_repository_impl → ride_management_remote_data_source → Firestore)
     → historyRepository.fetchRideStudents (ride_history_repository_impl → ride_history_remote_data_source → Firestore)
     → if open/full: Bloc opens WebSocket DIRECTLY → VPS wss://.../location/watch/{rideId}?token=...
         server → {type:connected} | {type:catchUp, entries[]} | {type:location} | {type:ended}
```
```mermaid
sequenceDiagram
    actor V as Parent/Teacher
    participant P as RideTrackingPage
    participant B as RideTrackingBloc
    participant RR as Ride/History Repos
    participant FS as Firestore
    participant WS as VPS watch WebSocket
    V->>P: open ride
    P->>B: RideTrackingStarted(rideId, viewerUid, role)
    B->>RR: watchActiveRide + fetchRideStudents
    RR->>FS: read ride + rideStudents
    FS-->>B: ride (open/full) → mode=live
    B->>WS: connect /location/watch/{rideId}?token=...
    WS-->>B: {type:catchUp, entries[]} (path so far)
    B->>B: _CatchUpReceived → liveTrail
    WS-->>B: {type:location} (continuous)
    B->>B: RideTrackingLocationReceived → liveTrail + marker
    WS-->>B: {type:ended} / socket closed
    B->>B: RideTrackingEnded → mode=historical → fetchLocationHistory
```

---

## COMPLAINT (UC04: File a complaint — parent only)

### UC: File a complaint about a completed ride
```
User(parent) → FileComplaintSheet (file_complaint_sheet.dart)
     → Bloc(complaint_bloc.dart: ComplaintFormSubmitted)
     → UseCase(submit_complaint.dart) → Repo(complaint_repository_impl.dart)
     → DataSource(complaint_remote_data_source.dart) → Firestore(/complaints/{auto})
Entry points: history card button, ride detail page button, or /file-complaint picker.
```
```mermaid
sequenceDiagram
    actor P as Parent
    participant E as Entry (card / detail / picker)
    participant S as FileComplaintSheet
    participant B as ComplaintBloc
    participant UC as SubmitComplaint
    participant R as ComplaintRepositoryImpl
    participant DS as ComplaintRemoteDataSource
    participant FS as Firestore
    P->>E: tap File Complaint (completed ride)
    E->>S: open sheet with Ride + parentId/name
    P->>S: subject + description, Submit
    S->>B: ComplaintFormSubmitted(...)
    B->>UC: call(Complaint{status: open})
    UC->>R: submitComplaint()
    R->>DS: submitComplaint()
    DS->>FS: complaints.add({parentId, driverId, rideId, snapshots, subject, description, open})
    FS-->>B: ok → success
    B-->>S: close sheet + snackbar
```

### UC: Replay completed ride (historical, Firestore)
```
User → Page(ride_tracking_page.dart) → Bloc(RideTrackingStarted, ride completed)
     → historyRepository.fetchLocationHistory (ride_history_remote_data_source) → Firestore(rides/{id}/locationLogs)
        (reads BOTH segment docs and flat docs → flatten + sort by timestamp)
     → Replay controls: RideTrackingReplayStarted/Paused/Reset/SpeedChanged drive replayIndex over locationHistory
```
</content>
