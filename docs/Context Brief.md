---
title: ALTIS Context Brief
type: guide
status: active
updated: 2026-12-26
code_refs:
  - pubspec.yaml
  - packages/altis_core/lib/
  - supabase/migrations/
related:
  - docs/Glossary.md
  - docs/adrs/001-polymorphic-workout-engine.md
  - docs/adrs/002-offline-first-supabase-sync.md
  - docs/adrs/003-rls-multi-tenant-isolation.md
---

## Why
Multi-group athletic clubs run concurrent training tracks—strength, conditioning, sport-specific skill, mobility/recovery, and hybrid periodization—across athletes of varying capability. Spreadsheets fragment execution, while online-only fitness apps stall in low-signal gym environments. ALTIS unifies multi-category programming and gym-floor execution under one tenant-isolated, offline-first platform.

## What
ALTIS is a Flutter + Supabase Melos monorepo shipping two focused applications over shared packages, targeting a Multi-Discipline Strength & Conditioning / Hybrid Athletic Club baseline with operator-provisioned club onboarding backed by a multi-club RLS schema:
- **`altis_coach`** (Web/Tablet/Desktop): Club and training-group administration, exercise/cue management, polymorphic program authoring with tier scaling (`rx`, `performance`, `foundations`), and readiness/adherence triage.
- **`altis_athlete`** (iOS/Android): Offline-first daily workout runner with integrated timers, auto-scaled load targets, ≤2-tap set/round logging, and pre/post-session check-ins.
- **Supabase Cloud Core**: Postgres with strict Row-Level Security (`club_id` + role isolation), Supabase Auth, private club Storage buckets (`club-media`) for form cues, and Deno Edge Functions for privileged workflows.

## Rules
- **Polymorphic core:** All five program categories compose shared `workout_blocks` and typed `block_items` prescriptions; never create per-category workout tables.
- **Gym-floor first:** Active workout execution, timers, cached cues, and set logging write locally to Drift/SQLite + `sync_outbox` first and sync idempotently to Supabase; network latency must never block logging.
- **Database-enforced tenancy:** Every exposed Postgres table enforces RLS with explicit `TO authenticated` policies; client filtering is never a security boundary.
- **Pure core boundary:** `packages/altis_core` contains pure Dart domain logic with zero Flutter, Drift, or Supabase imports; shared UI routes exclusively through `packages/altis_ui`.
- **Non-medical scope:** Mobility and recovery tracks provide general athletic coaching guidance only—never medical diagnosis, physical therapy prescriptions, or clinical treatment.
- **Secrets hygiene:** Supabase URLs and publishable keys are injected via `--dart-define` / `.env` and never committed; `service_role` keys exist solely inside server-side Edge Functions.

## Where
- Workspace configuration & Melos scripts: `pubspec.yaml`
- Pure-Dart domain models & polymorphic engine: `packages/altis_core/lib/`
- Shared design system & l10n catalog: `packages/altis_ui/lib/`
- Feature & sync modules: `packages/modules/`
- Client apps: `apps/altis_athlete/` and `apps/altis_coach/`
- Postgres schema, RLS, pgTAP & Edge Functions: `supabase/`
