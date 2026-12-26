---
title: Seed deterministic multi-group demo club & end-to-end offline-to-Supabase smoke test
area: OPS
status: next
rank: 180
needs:
  - DATA-2
  - SYNC-1
  - AUTH-1
milestone: M01
---

## Problem
Contributors and CI need a repeatable Multi-Discipline S&C / Hybrid Athletic Club dataset (`Apex Hybrid Athletic Club`) and an automated smoke test proving offline logging reconciles end-to-end with RLS-protected Supabase tables.

## Change
1. Maintain `supabase/seed.sql` with 3 training groups (`Competition Squad`, `Foundations Strength`, `Metabolic Engine`), seed exercises, and a hybrid workout containing Strength (`pct_1rm`), Conditioning (`emom`), and Mobility (`hold_breath`) blocks.
2. Add an end-to-end integration test executing an offline hybrid workout via `GymFloorSetLogger`, replaying `OutboxSyncWorker.flushOnce()` twice against local Supabase, and asserting exact row counts and RLS isolation.

## Done when
- `supabase db reset --local` deterministically populates Apex Hybrid Athletic Club every run.
- Offline-to-Supabase smoke test verifies 0 duplicate `set_logs` and 0 cross-club reads.
- `M01` gate criteria are satisfied and recorded in `plans/HANDOFF.md`.

## Verify
```bash
supabase db reset --local
supabase test db
melos run check
melos run check_docs
```
