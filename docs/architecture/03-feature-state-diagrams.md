# 3 — Feature (BLoC) State Diagrams

One diagram per BLoC. Transitions are labelled with the **event** that causes them.

## AuthBloc
States are distinct classes (not an enum). Driven by a `watchCurrentUser()` Firestore/Auth stream plus explicit requests.

```mermaid
stateDiagram-v2
    [*] --> AuthInitial
    AuthInitial --> AuthLoading: AuthLogin/Register/Google/Onboarding/Forgot/Logout Requested
    AuthInitial --> AuthAuthenticated: stream emits user
    AuthInitial --> AuthUnauthenticated: stream emits null

    AuthLoading --> AuthAuthenticated: login/register/onboarding success
    AuthLoading --> AuthOAuthOnboardingRequired: Google ok but no profile doc
    AuthLoading --> AuthPasswordResetEmailSentSuccess: reset email sent
    AuthLoading --> AuthUnauthenticated: logout success
    AuthLoading --> AuthFailureState: any failure

    AuthAuthenticated --> AuthUnauthenticated: stream emits null (logout/expiry)
    AuthAuthenticated --> AuthAuthenticated: profile doc updated (stream)
    AuthFailureState --> AuthLoading: retry
    AuthOAuthOnboardingRequired --> AuthLoading: AuthCompleteOnboardingRequested
```
Note: `_AuthProfileStreamUpdated` (internal) is the stream-fed event that flips between `AuthAuthenticated`/`AuthUnauthenticated`.

## DashboardBloc

```mermaid
stateDiagram-v2
    [*] --> DashboardInitial
    DashboardInitial --> DashboardLoading: DashboardToggleAvailabilityRequested
    DashboardLoading --> DashboardAvailabilityUpdateSuccess: toggle ok
    DashboardLoading --> DashboardFailure: toggle failed
    DashboardInitial --> DashboardNavigateToActiveRide: DashboardCheckActiveRideRouting(activeRideId != null)
    DashboardInitial --> DashboardInitial: DashboardCheckActiveRideRouting(null)
    DashboardAvailabilityUpdateSuccess --> DashboardLoading: toggle again
```
⚠️ `DashboardCheckActiveRideRouting` is never dispatched by the UI (see [bugs](07-known-bugs.md)); the availability switch also resets to OFFLINE on each page build.

## BookingWizardBloc
Single immutable state with a `currentStep` enum + `isLoading`/`errorMessage`/`isSubmissionSuccess` flags.

```mermaid
stateDiagram-v2
    [*] --> chooseStudent: BookingWizardStarted (load roster/children)
    chooseStudent --> chooseAddress: BookingStudentSelected (student not already on a ride)
    chooseAddress --> chooseRoute: BookingAddressSelected (resolve school + distance)
    chooseRoute --> chooseDriver: BookingRouteSelected (load available drivers)
    chooseDriver --> confirmSummary: BookingDriverSelected (compute fare)
    confirmSummary --> [*]: BookingFormSubmitted → isSubmissionSuccess

    chooseAddress --> chooseStudent: BookingStepBackRequested
    chooseRoute --> chooseAddress: BookingStepBackRequested
    chooseDriver --> chooseRoute: BookingStepBackRequested
    confirmSummary --> chooseDriver: BookingStepBackRequested

    note right of chooseRoute
        Guard: if no available drivers,
        stays put with errorMessage.
    end note
```

## GuardianLinkingBloc
Two orthogonal sub-states: a live link stream + a search/action status pair.

```mermaid
stateDiagram-v2
    state "Linked students stream" as S {
        [*] --> Idle
        Idle --> Streaming: WatchLinkedStudentsEvent
        Streaming --> Buckets: LinkedStudentsUpdatedEvent\n(approved/pending/rejected)
        Buckets --> Buckets: stream update
    }
    state "Search status" as Q {
        [*] --> initial
        initial --> loading: SearchStudentEvent
        loading --> success: student found
        loading --> failure: not found / error
    }
    state "Action status" as A {
        [*] --> initial2
        initial2 --> loading2: SubmitLinkRequestEvent / RemoveLinkEvent
        loading2 --> success2: ok
        loading2 --> failure2: error
    }
```

## ProfileBloc

```mermaid
stateDiagram-v2
    [*] --> ProfileInitial
    ProfileInitial --> ProfileLoading: LoadUserProfileEvent
    ProfileLoading --> ProfileLoaded: profile fetched
    ProfileLoading --> ProfileError: fetch failed
    ProfileLoaded --> ProfileLoading: UpdateGenericProfileFieldsEvent / SaveParentHomeAddressEvent
    ProfileLoading --> ProfileActionSuccess: update/save ok
    ProfileLoading --> ProfileError: update/save failed
```
⚠️ After `ProfileActionSuccess` the page no longer holds a `ProfileLoaded` user; it must re-dispatch `LoadUserProfileEvent` to show fresh data.

## RideDispatchBloc

```mermaid
stateDiagram-v2
    [*] --> initial
    initial --> loading: RideDispatchStarted (watch ride + students)
    loading --> ready: _RideUpdated (first snapshot)
    loading --> error: _StreamError
    ready --> ready: accept/reject student (per-card spinner), stream updates
    ready --> startingRide: RideDispatchStartRidePressed (grab GPS)
    startingRide --> navigating: startRide success → go /active-ride
    startingRide --> ready: startRide failure (errorMessage)
    ready --> error: _StreamError
```

## ActiveRideBloc

```mermaid
stateDiagram-v2
    [*] --> initial
    initial --> loading: ActiveRideStarted
    loading --> ongoing: _ActiveRideRideUpdated (first snapshot)
    loading --> error: _ActiveRideStreamError
    ongoing --> ongoing: location tick, students update, accept/reject/cancel,\nconfirm payment, complete stop, start/stop stream
    ongoing --> completing: ActiveRideCompleted
    completing --> completed: completeRide ok → go /dashboard
    completing --> ongoing: completeRide failed (errorMessage)
    ongoing --> error: stream error
```
Side flags on the single state: `isStreaming` (RTMP), `rtmpUrl`/`hlsUrl`/`watchableUrl`, `studentActionMap` (per-student spinner).

## RideTrackingBloc
Status + `mode` (live/historical) + `replayStatus`.

```mermaid
stateDiagram-v2
    [*] --> initial
    initial --> loading: RideTrackingStarted
    loading --> live: ride is open/full → connect WS
    loading --> historical: ride completed → fetchLocationHistory
    loading --> error: _TrackingError

    state live {
        [*] --> waiting
        waiting --> ready: first location / _CatchUpReceived
        ready --> ready: RideTrackingLocationReceived
        ready --> [*]: RideTrackingEnded
    }
    live --> historical: RideTrackingEnded (socket closed / ended)

    state historical {
        [*] --> idle
        idle --> playing: RideTrackingReplayStarted
        playing --> paused: RideTrackingReplayPaused
        paused --> playing: RideTrackingReplayStarted
        playing --> done: reached end
        done --> playing: restart
        idle --> idle: RideTrackingReplaySpeedChanged
    }
```

## ComplaintBloc

```mermaid
stateDiagram-v2
    [*] --> initial
    initial --> submitting: ComplaintFormSubmitted
    submitting --> success: complaint written to /complaints
    submitting --> failure: write failed (errorMessage)
```
Single state with a `ComplaintSubmitStatus` enum. On `success` the sheet closes + shows a confirmation snackbar; on `failure` it shows the error and stays open.

## RideHistoryBloc

```mermaid
stateDiagram-v2
    [*] --> initial
    initial --> loading: RideHistoryStarted / FilterChanged / RefreshRequested
    loading --> loaded: page fetched
    loading --> error: fetch failed
    loaded --> loadingMore: RideHistoryNextPageRequested (driver only)
    loadingMore --> loaded: next page appended
    loaded --> loaded: _RideHistoryRideUpdated (live ongoing ride in list updates)
```
</content>
