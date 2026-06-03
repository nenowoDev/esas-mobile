# 1 — Routes

All routes are declared as feature "slices" and aggregated in [`app_router.dart`](../../lib/core/router/app_router.dart). Initial location: `/login`. Navigation re-evaluates on every `AuthBloc` state change via `BlocRefreshListenable`.

## Route table

| Path | Page | Bloc provided | Guard / notes | Source |
|------|------|---------------|---------------|--------|
| `/login` | `LoginPage` | — (uses global `AuthBloc`) | Public | [auth_routes.dart](../../lib/core/router/auth_routes.dart) |
| `/role-selection` | `RoleSelectionPage` | — | Public | auth_routes.dart |
| `/register/:roleType` | `RegisterPage` | — | Public. `roleType` ∈ `driver` \| `parent` \| `teacher` (default `parent`) | auth_routes.dart |
| `/oauth-onboarding` | `OauthOnboardingPage` | — | Only reachable in `AuthOAuthOnboardingRequired` | auth_routes.dart |
| `/driver-pending` | `DriverPendingPage` | — | Driver whose `status == pending` | auth_routes.dart |
| `/suspended` | `AccountRestrictedPage` | — | Any user with `status == suspended` | auth_routes.dart |
| `/dashboard` | `DashboardPage` | `DashboardBloc` | Authenticated | [dashboard_routes.dart](../../lib/core/router/dashboard_routes.dart) |
| `/book-ride` | `BookingWizardPage` | `BookingWizardBloc` (`..BookingWizardStarted(isTeacher)`) | Authenticated guardian/teacher | [booking_wizard_routes.dart](../../lib/core/router/booking_wizard_routes.dart) |
| `/my-children` | `LinkedStudentsPage` | `GuardianLinkingBloc` | Authenticated parent | [guardian_linking_routes.dart](../../lib/core/router/guardian_linking_routes.dart) |
| `/link-children-wizard` | `LinkStudentWizardPage` | `GuardianLinkingBloc` | Authenticated parent | guardian_linking_routes.dart |
| `/profile` | `ProfilePage` | `ProfileBloc` | Authenticated | [profile_routes.dart](../../lib/core/router/profile_routes.dart) |
| `/ride-dispatch` | `_RideDispatchShell` → `RideDispatchPage` or `ActiveRidePage` | `RideDispatchBloc` then `ActiveRideBloc` | Driver. Shell auto-promotes to active ride if `rideStatus` is `open`/`full` | [ride_management_routes.dart](../../lib/core/router/ride_management_routes.dart) |
| `/active-ride` | `_ActiveRideShell` → `ActiveRidePage` | `ActiveRideBloc` | Driver with `activeRideId` | ride_management_routes.dart |
| `/ride-history` | `RideHistoryListPage` | `RideHistoryBloc` | Authenticated; role decides driver vs guardian query | [ride_history_routes.dart](../../lib/core/router/ride_history_routes.dart) |
| `/ride-history/:rideId` | `RideTrackingPage` | `RideTrackingBloc` | Authenticated; live (WS) or historical (replay) per ride status. Parents see a "File Complaint" button on completed rides | ride_history_routes.dart |
| `/file-complaint` | `FileComplaintPickerPage` | `RideHistoryBloc` (lists completed rides) | Parent-only; pick a completed ride → complaint sheet | [complaint_routes.dart](../../lib/core/router/complaint_routes.dart) |

### Referenced-but-undefined routes (see [bugs](07-known-bugs.md))
- `/profile-debug-center` and `/booking-debug` are pushed from the dashboard "System Diagnostics" sheet but **no route is registered** → fall through to `NavigationErrorPage`.

## Redirect state machine

The global `redirect` in `app_router.dart` runs on every navigation and every `AuthBloc` emission:

```mermaid
stateDiagram-v2
    [*] --> CheckAuth

    CheckAuth --> Login: AuthUnauthenticated / AuthInitial\n(and not already on an auth page)
    CheckAuth --> OAuthOnboarding: AuthOAuthOnboardingRequired
    CheckAuth --> Authed: AuthAuthenticated

    state Authed {
        [*] --> RoleStatusCheck
        RoleStatusCheck --> Suspended: status == suspended
        RoleStatusCheck --> DriverPending: role == driver && status == pending
        RoleStatusCheck --> Dashboard: on an auth/onboarding page → redirect to /dashboard
        RoleStatusCheck --> Allow: otherwise (stay on requested route)
    }

    Login --> [*]
    OAuthOnboarding --> [*]
    Suspended --> [*]
    DriverPending --> [*]
    Dashboard --> [*]
    Allow --> [*]
```

**Auth pages** (no redirect away while unauthenticated): `/login`, `/role-selection`, `/register/*`.

## Navigation edges (who routes where)

```mermaid
flowchart TD
    Login["/login"] -->|Create account| RoleSel["/role-selection"]
    Login -->|Google sign-in needs profile| OAuth["/oauth-onboarding"]
    RoleSel -->|driver/parent/teacher| Reg["/register/:roleType"]
    Login --> Dash["/dashboard"]
    OAuth --> Dash

    Dash -->|drawer / driver pending| DriverPending["/driver-pending"]
    Dash -->|suspended| Suspended["/suspended"]
    Dash -->|drawer / profile header| Profile["/profile"]
    Dash -->|driver card| Dispatch["/ride-dispatch"]
    Dash -->|driver & guardian card| History["/ride-history"]
    Dash -->|guardian card| Book["/book-ride"]
    Dash -->|guardian card| Children["/my-children"]
    Dash -->|logout| Login

    Children -->|Add child| LinkWiz["/link-children-wizard"]
    Dispatch -->|Start Ride| Active["/active-ride"]
    History -->|tap a ride| Track["/ride-history/:rideId"]
    Active -->|Complete Ride| Dash
```
</content>
