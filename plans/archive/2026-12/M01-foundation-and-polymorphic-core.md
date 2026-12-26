---
title: Foundation, Multi-Tenant Auth & Polymorphic Core
milestone: M01
horizon: H1
status: done
target: Monorepo, Supabase schema + RLS/pgTAP, pure-Dart polymorphic engine, Drift outbox sync, and operator-provisioned club invite flow.
gate: 100% pgTAP cross-club & 4-role tests pass; altis_core validates all 5 program categories at >=90% coverage; melos run check and check_docs pass in CI.
kill: If polymorphic JSONB requires category-specific DDL forks or RLS latency exceeds 25ms p95 on 50k seeded set_logs, pause M02 UI work and refactor schema/indexes first.
---

## Scope
Establish the technical foundation shared by both `altis_coach` and `altis_athlete` for a Multi-Discipline Strength & Conditioning / Hybrid Athletic Club: Melos 8 package isolation, Postgres tenancy + polymorphic tables, RLS + pgTAP verification, pure-Dart block/metric engine, Drift/SQLite local cache with idempotent outbox sync, `altis_ui` tokens, and operator-provisioned club + invite Edge Functions.

## Explicit Non-Goals
- Full Coach Studio drag-and-drop UI (`M02`) and full Athlete Workout Runner UI (`M03`).
- Multi-week mesocycle wave cloning (`M04`), readiness triage dashboard (`M05`), or video media prefetch (`M06`).
- Self-serve multi-club SaaS signup, billing, wearables, nutrition, or social feeds (`M07` / H3 anti-bloat gate).

## Task Sequence
- `OPS-1` (110) — Melos workspace, boundary lints & unified `check` / `check_docs` gate
- `DATA-1` (120) — Postgres migrations for tenancy, polymorphic blocks & execution logs
- `CORE-1` (130) — Pure-Dart polymorphic block, prescription & metric union engine
- `DATA-2` (140) — Supabase RLS policies, `private` helpers & pgTAP isolation suite
- `AUTH-1` (150) — `altis_auth` session/role context & invite Edge Functions
- `SYNC-1` (160) — `altis_sync` Drift local cache & idempotent outbox sync engine
- `UI-1` (170) — `altis_ui` design tokens, gym-floor themes & metric keypad primitive
- `OPS-2` (180) — Deterministic multi-group club seed & offline-to-Supabase smoke test
