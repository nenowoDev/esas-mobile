# 2 — Page Actions

Every page, the BLoC event(s) and/or navigation it can trigger. "Action" = a thing the user can do on that screen.

## Auth

### LoginPage — `/login`
| Action | Effect |
|--------|--------|
| Enter email + password, tap Login | `AuthBloc.add(AuthLoginRequested(email, password))` |
| Tap "Sign in with Google" | `AuthBloc.add(AuthGoogleSignInRequested())` |
| Tap "Forgot password" | `AuthBloc.add(AuthForgotPasswordRequested(email))` |
| Tap "Create account" | `context.push('/role-selection')` |

### RoleSelectionPage — `/role-selection`
| Action | Effect |
|--------|--------|
| Choose **Driver** | `context.push('/register/driver')` |
| Choose **Parent** | `context.push('/register/parent')` |
| Choose **Teacher** | `context.push('/register/teacher')` |
| Back | `context.pop()` |

### RegisterPage — `/register/:roleType`
| Action | Effect |
|--------|--------|
| Fill form (name, phone, email, password; vehicle info if driver) + Submit | `AuthBloc.add(AuthRegisterRequested(...))` |

### OauthOnboardingPage — `/oauth-onboarding`
| Action | Effect |
|--------|--------|
| Complete profile (role, name, phone, vehicle if driver) + Submit | `AuthBloc.add(AuthCompleteOnboardingRequested(...))` |

### DriverPendingPage — `/driver-pending`, AccountRestrictedPage — `/suspended`
| Action | Effect |
|--------|--------|
| (Informational) Logout | `AuthBloc.add(AuthLogoutRequested())` |

## Dashboard

### DashboardPage — `/dashboard`
Workspace shown depends on role (`driver` → driver workspace; `guardian`/`parent`/`teacher` → guardian workspace).
| Action | Visible to | Effect |
|--------|-----------|--------|
| Toggle "Broadcast Availability" switch | Driver | `DashboardBloc.add(DashboardToggleAvailabilityRequested(isAvailable))` |
| Card **Ride Management** | Driver | `context.push('/ride-dispatch')` |
| Card **Ride History** | Driver, Guardian | `context.push('/ride-history')` |
| Card **Book Ride** | Guardian | `context.push('/book-ride')` |
| Card **Children Link** | Parent only | `context.push('/my-children')` (hidden for teachers) |
| Card **File Complaint** | Parent only | `context.push('/file-complaint')` |
| Drawer → Dashboard Home / My Profile | All | `context.go('/dashboard'|'/profile')` |
| Drawer → Terminate Session | All | `AuthBloc.add(AuthLogoutRequested())` |
| Profile header (drawer) | All | `context.go('/profile')` |
| Bug-report icon → Diagnostics sheet | All | pushes `/profile-debug-center`, `/booking-debug` (**undefined routes**) |

## Booking Wizard

### BookingWizardPage — `/book-ride`
A 5-step wizard driven by `BookingWizardState.currentStep`.
| Action | Effect |
|--------|--------|
| (on open) | `BookingWizardStarted(isTeacher)` → loads students roster (teacher) or linked children (parent) |
| Step 1: pick a student | `BookingStudentSelected(student)` → step `chooseAddress` |
| Step 2: pick an address | `BookingAddressSelected(address)` → resolves school + distance → step `chooseRoute` |
| Step 3: pick route type (home/school) | `BookingRouteSelected("home"|"school")` → loads available drivers → step `chooseDriver` |
| Step 4: pick a driver | `BookingDriverSelected(driver)` → computes fare → step `confirmSummary` |
| Step 5: confirm booking | `BookingFormSubmitted()` → `requestRideSeat` |
| Back (any step) | `BookingStepBackRequested()` → previous step |
| Close / after success | `context.pop()` |

## Guardian Linking

### LinkedStudentsPage — `/my-children`
| Action | Effect |
|--------|--------|
| (on open) | `WatchLinkedStudentsEvent(parentId)` → streams approved/pending/rejected buckets |
| Tap **Add child** (FAB) | `context.push('/link-children-wizard')` |
| Remove a link (dialog confirm) | `RemoveLinkEvent(studentId, parentId)` |
| Back | `context.pop()` |

### LinkStudentWizardPage — `/link-children-wizard`
| Action | Effect |
|--------|--------|
| Enter student code, Search | `SearchStudentEvent(studentCode)` |
| Confirm link on found student | `SubmitLinkRequestEvent(...)` → pops back on success |
| Back | `context.pop()` |

## Profile

### ProfilePage — `/profile`
| Action | Effect |
|--------|--------|
| (on open) | `LoadUserProfileEvent(uid)` |
| Edit generic fields (name, phone, …) + Save | `UpdateGenericProfileFieldsEvent(user)` |
| Parent: pick home address via map picker + Save | `SaveParentHomeAddressEvent(parentId, homeAddress)` (map picker is `MapPickerDialog`) |
| Back / done | `context.pop()` or `context.go('/dashboard')` |

## Ride Management — Dispatch

### RideDispatchPage — `/ride-dispatch`
| Action | Effect |
|--------|--------|
| (on open via shell) | `RideDispatchStarted(rideId, seatCapacity)` → watches ride + rideStudents |
| Accept a pending request | `RideDispatchStudentAccepted(studentId)` |
| Reject a pending request | `RideDispatchStudentRejected(studentId)` |
| Tap **Start Ride** (FAB) | `RideDispatchStartRidePressed(driverId)` (BLoC grabs GPS) → on success navigates `/active-ride` |
| Back | `context.pop()` or `context.go('/dashboard')` |

## Ride Management — Active Ride

### ActiveRidePage — `/active-ride`
| Action | Effect |
|--------|--------|
| (on open) | `ActiveRideStarted(rideId, driverId)` → watch streams, connect WS, start GPS timer, fetch stream URLs |
| Tap **Go Live** | starts RTMP publish (`CameraController.startVideoStreaming`) + `ActiveRideStreamStartPressed()` |
| Tap **Stop Stream** | stops RTMP + `ActiveRideStreamStopPressed()` |
| Show/hide camera PiP | local `setState` (UI only) |
| "Arrived" at a stop | local `setState` (reveals stop card) |
| Confirm a stop (pickup/dropoff) | `ActiveRideRouteStopCompleted(seq, studentIds, type)` |
| Confirm cash payment (sheet) | `ActiveRidePaymentConfirmed(studentId)` |
| Mark student absent / cancel | `ActiveRideStudentCancelled(studentId)` |
| Accept incoming mid-ride request | `ActiveRideIncomingStudentAccepted(studentId)` |
| Reject incoming mid-ride request | `ActiveRideIncomingStudentRejected(studentId)` |
| Tap **Complete Ride** | `ActiveRideCompleted()` → on completed, `context.go('/dashboard')` |
| (background GPS, automatic) | `ActiveRideLocationTicked(...)` every 5 s |

## Ride Management — History & Tracking

### RideHistoryListPage — `/ride-history`
| Action | Effect |
|--------|--------|
| (on open) | `RideHistoryStarted(uid, role)` |
| Scroll to bottom (driver) | `RideHistoryNextPageRequested()` |
| Change filter (status/date) | `RideHistoryFilterChanged(filter)` |
| Pull to refresh | `RideHistoryRefreshRequested()` |
| Tap a ride card | `context.push('/ride-history/{rideId}')` |

### RideTrackingPage — `/ride-history/:rideId`
| Action | Effect |
|--------|--------|
| (on open) | `RideTrackingStarted(rideId, viewerUid, viewerRole)` → live (WS) if `open`/`full`, else historical |
| Toggle camera lock | `RideTrackingCameraLockToggled()` |
| Replay: play | `RideTrackingReplayStarted()` (historical only) |
| Replay: pause | `RideTrackingReplayPaused()` |
| Replay: reset | `RideTrackingReplayReset()` |
| Replay: speed slider (0.5×–8×) | `RideTrackingReplaySpeedChanged(speed)` |
| Expand live-stream video | local `setState` (loads YouTube WebView) |
| Back | `Navigator.pop()` |
| (automatic) live WS frame | `RideTrackingLocationReceived(...)` |
| (automatic) late-join catch-up | `_CatchUpReceived(entries)` |
| (automatic) ride ended | `RideTrackingEnded()` → switch to historical |
| Parent: **File Complaint** (completed ride) | opens `FileComplaintSheet` |

## Complaint (parent-only)

### FileComplaintSheet (modal, from card / detail page / picker)
| Action | Effect |
|--------|--------|
| Enter subject + description, Submit | `ComplaintBloc.add(ComplaintFormSubmitted(...))` → writes `/complaints/{auto}` |
| (on success) | sheet closes + confirmation snackbar |

### FileComplaintPickerPage — `/file-complaint`
| Action | Effect |
|--------|--------|
| (on open) | `RideHistoryBloc.add(RideHistoryStarted(uid, guardian))`; list filtered to completed |
| Tap a completed ride | opens `FileComplaintSheet` for that ride |

### RideHistoryListPage — extra (parent)
| Action | Effect |
|--------|--------|
| **File Complaint** on a completed ride card | opens `FileComplaintSheet` |
</content>
