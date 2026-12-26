---
title: Build Drift/SQLite local cache schema & idempotent outbox sync engine in altis_sync
area: SYNC
status: next
rank: 160
needs:
  - CORE-1
  - DATA-1
milestone: M01
---

## Problem
Active workout execution on the gym floor must never block on network access or lose sets across app kills and flaky cellular reconnects.

## Change
1. Implement Drift/SQLite local tables mirroring published workouts, exercises, benchmarks, local `workout_sessions`, `set_logs`, `sync_outbox`, and `sync_dead_letter` inside `packages/modules/altis_sync`.
2. Implement the Supabase `SyncTransport` adapter calling `public.sync_push_batch(jsonb)` with batch cap 50, exponential backoff (2s → 60s), and watermark delta pull (`updated_at > last_pulled_at`).
3. Add fault-injection unit tests verifying 0 lost sets and 0 duplicates across 3 consecutive retry storms.

## Done when
- `GymFloorSetLogger` writes atomically to Drift + `sync_outbox` in <15ms offline.
- Replaying identical `idempotency_key` operations across repeated retries results in exactly one row in `public.set_logs`.
- Permanent 4xx payloads quarantine into `sync_dead_letter` without stalling valid queued items.

## Verify
```bash
dart test packages/modules/altis_sync/test/
melos run check
```
