---
title: Author initial Supabase Postgres migrations for tenancy, polymorphic blocks & execution logs
area: DATA
status: now
rank: 120
needs: []
milestone: M01
---

## Problem
ALTIS requires a normalized multi-club Postgres schema that supports all five training categories without per-category workout tables while keeping offline UUIDv7 inserts and RLS queries fast.

## Change
1. Author `supabase/migrations/20261226000001_initial_schema.sql` defining `clubs`, `club_memberships`, `training_groups`, `group_memberships`, `club_invites`, `exercises`, `programs`, `program_assignments`, `program_weeks`, `workout_templates`, `workout_blocks`, `block_items`, `workout_sessions`, `set_logs`, and `athlete_benchmarks`.
2. Enforce `schema_v` JSONB `CHECK` constraints, `mobility_recovery` non-medical ack constraint, `text`/`timestamptz`/`numeric` types, and explicit B-tree/GIN indexes on every FK and RLS predicate column.
3. Author `supabase/migrations/20261226000003_sync_push_batch_rpc.sql` for idempotent offline batch upserts.

## Done when
- `supabase db reset --local` applies all migrations cleanly on Postgres 15+ with zero warnings.
- Every foreign key column and `club_id` column has an explicit index verified via `pg_index`.
- `docs/adrs/001-polymorphic-workout-engine.md` and `docs/Glossary.md` `code_refs` match the migration files.

## Verify
```bash
supabase db reset --local
supabase db advisors --local
melos run check_docs
```
