---
title: Author initial Supabase Postgres migrations for tenancy, polymorphic blocks & execution logs
area: DATA
status: done
rank: 120
needs: []
milestone: M01
---

## Problem
ALTIS requires a normalized multi-club Postgres schema that supports all five training categories without per-category workout tables while keeping offline UUIDv7 inserts and RLS queries fast.

## Change
1. Authored `supabase/migrations/20261226000001_initial_schema.sql` defining all 15 tables (`clubs` → `athlete_benchmarks`), `schema_v` JSONB `CHECK` constraints, `mobility_recovery` non-medical ack constraint, and `text`/`timestamptz`/`numeric` types.
2. Authored `supabase/migrations/20261226000003_sync_push_batch_rpc.sql` for idempotent offline batch upserts (`SECURITY INVOKER`).
3. Hardened via forward-only `supabase/migrations/20261226000004_rls_and_tenancy_hardening.sql`: composite `(club_id, id)` unique keys & `(club_id, <parent_id>)` foreign keys (Postgres 15 column-list `on delete set null (<col>)`), full non-partial leading indexes covering 100% of FKs, cross-club exercise scope trigger, and `athlete_benchmark` + strict key/timestamp validation in `sync_push_batch`.

## Done when
- `supabase db reset --local` applies all migrations cleanly on Postgres 15+ with zero warnings.
- Every foreign key constraint has a full non-partial leading-column index verified by pgTAP.
- `supabase db advisors` reports 0 `ERROR`/`WARN` findings in CI.

## Verify
```bash
supabase db reset --local
supabase test db
supabase db advisors
melos run check_docs
```
