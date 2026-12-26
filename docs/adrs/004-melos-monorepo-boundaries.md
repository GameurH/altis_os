---
title: ADR-004 Melos Monorepo Architecture & Pure-Dart Core Boundaries
type: adr
status: active
updated: 2026-12-26
code_refs:
  - pubspec.yaml
  - scripts/check_boundaries.sh
  - packages/altis_core/pubspec.yaml
  - packages/altis_ui/pubspec.yaml
related:
  - docs/Context Brief.md
  - docs/adrs/005-altis-ui-design-system-layers.md
---

## Why
ALTIS ships two distinct applications—`altis_athlete` (mobile gym-floor runner) and `altis_coach` (web/tablet/desktop Coach Studio)—that share identical polymorphic workout schemas, load math, sync contracts, and design tokens. Without hard package boundaries, Flutter widget imports creep into domain logic, slowing tests and creating tight coupling between coach and athlete apps.

## What
ALTIS uses a **Dart Pub Workspace managed by Melos 8** (`workspace:` and `melos:` sections in root `pubspec.yaml`) with strict acyclic dependency layers:
1. `packages/altis_core` — **Pure Dart only** (domain enums, sealed polymorphic workout engine, `%1RM` calculator, UUIDv7, sync contracts).
2. `packages/altis_ui` — **Shared Flutter design system** depending solely on `flutter` and `altis_core`.
3. `packages/modules/altis_*` — Seven cohesive modules (`altis_auth`, `altis_club`, `altis_programs`, `altis_session`, `altis_sync`, `altis_media`, `altis_analytics`) depending downward on `altis_core`, `altis_ui`, and explicit infrastructure siblings (`altis_sync`, `altis_auth`).
4. `apps/altis_athlete` & `apps/altis_coach` — Thin composition roots wiring `GetIt` dependency injection and `go_router` navigation.

## Rules
- `packages/altis_core` MUST have zero imports of `package:flutter/*`, `supabase_flutter`, or `drift`.
- `packages/altis_ui` MUST have zero imports of `supabase_flutter`, `drift`, or `packages/modules/*`.
- Feature modules MUST never import `apps/*` or form circular package dependencies.
- Every member package declares `resolution: workspace` and inherits root `analysis_options.yaml`.
- `scripts/check_boundaries.sh` enforces these boundaries mechanically in pre-commit and `melos run check`.

## Where
- Workspace & Melos 8 scripts: `pubspec.yaml`
- Mechanical boundary enforcer: `scripts/check_boundaries.sh`
- Core & UI packages: `packages/altis_core/`, `packages/altis_ui/`
- Apps & feature modules: `apps/`, `packages/modules/`
