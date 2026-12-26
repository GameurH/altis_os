---
title: Implement publish-program-week Edge Function, atomic publish RPC & hydrated Drift delta pull
area: DATA
status: done
rank: 230
needs:
  - COACH-2
milestone: M02
---

## Problem
Publishing a program week to multiple Training Groups requires an atomic server-side transaction with optimistic version locking and non-medical validation, and athletes need hydrated `workout_templates` (including nested blocks, items, and program metadata) synced incrementally into Drift so offline gym-floor sessions match published plans.

## Change
1. Add a forward-only Supabase migration introducing an atomic publish RPC using `SELECT ... FOR UPDATE` on `programs.version`, validating polymorphic blocks and non-medical acknowledgements, incrementing version/timestamps, and upserting `program_assignments`.
2. Complete `supabase/functions/publish-program-week/index.ts` verifying JWT and `club_memberships` RBAC, returning `409 Conflict` on stale version and `422 Unprocessable Entity` on invalid blocks or missing non-medical acks.
3. Upgrade `WatermarkDeltaPuller` in `packages/modules/altis_sync` to pull hydrated `workout_templates` with nested `workout_blocks(*, block_items(*))` and program metadata into Drift.
4. Add pgTAP assertions and complete a read-only `adversarial-review` covering authz, concurrency, and cross-club isolation.

## Done when
- Concurrent publish attempts with a stale `version` return HTTP `409` without mutating assignments or bumping version.
- Published weeks hydrate completely into Drift via `WatermarkDeltaPuller` with 0 cross-club reads.
- `supabase test db` and `supabase db advisors --local` pass with 0 ERROR/WARN findings.

## Verify
```bash
supabase db reset --local
supabase test db
melos run check
melos run check_docs
```
