# ESAS Mobile — Architecture Documentation

> Scope: **mobile app only** (`esas_mobile/lib`). The VPS/server is documented separately later.
> Generated from source on 2026-06-08. Diagrams use [Mermaid](https://mermaid.js.org/) (renders on GitHub/VS Code).

## Index

| # | File | Contents |
|---|------|----------|
| 1 | [01-routes.md](01-routes.md) | Every GoRouter route, guards, and the redirect state machine |
| 2 | [02-page-actions.md](02-page-actions.md) | Every page and all user actions it can perform |
| 3 | [03-feature-state-diagrams.md](03-feature-state-diagrams.md) | BLoC state diagrams for all features |
| 4 | [04-entity-state-diagrams.md](04-entity-state-diagrams.md) | Lifecycle state diagrams for domain entities/enums |
| 5 | [05-component-diagram.md](05-component-diagram.md) | Clean-architecture component/layer diagram |
| 6 | [06-sequence-diagrams.md](06-sequence-diagrams.md) | Sequence diagrams per use case (User → Bloc → UseCase → Repo → DataSource → backend) |
| 7 | [07-known-bugs.md](07-known-bugs.md) | Running log of bugs found & fixed (newest fixes at the relevant section) |
| 8 | [08-system-overview.md](08-system-overview.md) | System-wide architecture: mobile + VPS server + web admin, live tracking & video flow |
| 9 | [09-handoff.md](09-handoff.md) | **Start here when resuming** — what's done, what's pending/needs deploy, open decisions & TODOs |

## Feature map

The app follows **Clean Architecture** (presentation / domain / data) with **flutter_bloc** for state and **get_it** for DI. Navigation is **go_router**, reactively driven by `AuthBloc`.

| Feature | Folder | BLoC(s) |
|---------|--------|---------|
| Auth | `features/auth` | `AuthBloc` (global singleton) |
| Dashboard | `features/dashboard` | `DashboardBloc` |
| Booking Wizard | `features/booking-wizard` | `BookingWizardBloc` |
| Guardian Linking | `features/guardian-linking` | `GuardianLinkingBloc` |
| Profile | `features/profile` | `ProfileBloc` |
| Ride Management | `features/ride_management` | `RideDispatchBloc`, `ActiveRideBloc`, `RideHistoryBloc`, `RideTrackingBloc` |
| Complaint | `features/complaint` | `ComplaintBloc` (file), `MyComplaintsBloc` (list) — parent-only |

## Roles

- `UserRole`: `admin`, `driver`, `guardian`
- `GuardianRole` (only when `role == guardian`): `parent`, `teacher`
- `UserStatus`: `pending`, `approved`, `suspended`

Admin is web-only; the mobile app serves **driver**, **parent**, and **teacher**.
</content>
