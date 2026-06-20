# ESAS — Documentation Index

Docs for the ESAS ride-pooling system (mobile + `esas-web` admin + `esas_server` VPS).

## Source of truth

| Doc | What it is |
|---|---|
| [schemev2.md](schemev2.md) | **Firestore schema — source of truth.** Reconciled to the real wire format (verified against the mobile data models). |
| [firebaserules.md](firebaserules.md) | Firestore Security Rules (reference copy of the deployed rules). |

## Requirements & design (SRS-level reference, early planning)

| Doc | What it is |
|---|---|
| [requirements.md](requirements.md) | Functional requirements — use-case table by role. |
| [use-case.md](use-case.md) | Use-case descriptions grouped by module. |
| [interfaces.md](interfaces.md) | Screen / interface requirements per app. |
| [streamingrule.md](streamingrule.md) | RTMP encoder settings for the mobile stream. |

> The authoritative SRS/SDD/STD live in `…/PSM1-doc/Final/`; these are working references.

## Architecture (mobile app)

See [architecture/README.md](architecture/README.md) for the full set (routes, page
actions, state diagrams, components, sequences, system overview). Start there with
[architecture/09-handoff.md](architecture/09-handoff.md).

## Status & issue tracking

| Doc | What it is |
|---|---|
| [todo.md](todo.md) | Current open items only (deploys, bugs, deferred cleanups). |
| [audit-issues-2026-06.md](audit-issues-2026-06.md) | Cross-tier issue register from the June 2026 reverse-engineering pass. |
| [architecture/07-known-bugs.md](architecture/07-known-bugs.md) | Running log of mobile bugs found & fixed. |
