---
title: Offline Sync Protocol
type: guide
status: active
updated: 2026-12-26
code_refs:
  - packages/altis_core/lib/src/sync/sync_contracts.dart
  - packages/modules/altis_sync/lib/altis_sync.dart
  - packages/modules/altis_sync/lib/src/altis_local_database.dart
  - packages/modules/altis_sync/lib/src/drift_outbox_store.dart
  - packages/modules/altis_sync/lib/src/supabase_sync_transport.dart
  - packages/modules/altis_session/lib/altis_session.dart
  - supabase/migrations/20261226000003_sync_push_batch_rpc.sql
  - supabase/migrations/20261226000004_rls_and_tenancy_hardening.sql
  - supabase/migrations/20261226000005_publish_program_week_rpc.sql
related:
  - docs/adrs/002-offline-first-supabase-sync.md
  - docs/architecture/Tenancy and RLS Model.md
---

## Why
Gym-floor logging must survive zero connectivity, app backgrounding, and abrupt OS termination without dropping sets or producing duplicate records during flaky cellular reconnect storms.

## What
ALTIS implements a deterministic 3-stage offline-first loop:
1. **Local Atomic Commit:** `GymFloorSetLogger` mints an RFC 9562 time-ordered UUIDv7 ID and deterministic `idempotency_key` (`<session_id>:<block_item_id>:<set_index>`), writing both the local row and a `sync_outbox` record inside one SQLite transaction.
2. **Idempotent Batch Push:** `OutboxSyncWorker` sends up to 50 queued operations (each requiring non-empty `idempotency_key`, `client_updated_at`, and object `payload`) to Postgres `public.sync_push_batch(jsonb)` (`SECURITY INVOKER`).
   - `set_logs` deduplicate via `ON CONFLICT (idempotency_key)` using `client_updated_at` LWW guard.
   - `workout_sessions` enforce monotonic status transitions (`completed`/`abandoned` never revert to `in_progress`).
   - `athlete_benchmarks` upsert by `id` guarded by `measured_at >= existing.measured_at` and caller ownership RLS.
3. **Watermark Delta Pull & Retry Policy:** After push acknowledgment, clients pull rows incrementally scoped to their club and assigned groups (`updated_at > last_pulled_at` for mutable tables, `completed_at` / `measured_at` cursors for `set_logs` / `athlete_benchmarks`). `workout_templates` pulls use `WatermarkDeltaPuller.hydratedWorkoutSelect` to cache nested `workout_blocks`, `block_items`, and parent week/program metadata (normalizing `category` for offline `requiresNonMedicalBoundary` resolution via `AltisLocalDatabase.getCachedWorkoutTemplates`). Transient transport errors back off exponentially (2s → 60s cap); permanent 4xx rejections quarantine into a dead-letter store so subsequent sets continue syncing.

## Rules
- Never call Supabase directly from active workout-runner tap handlers; always write through `OutboxStore`.
- Every offline-creatable record MUST use `UuidV7.generate()` so Postgres primary-key inserts preserve B-tree locality.
- Never upgrade `public.sync_push_batch` to `SECURITY DEFINER`; RLS must evaluate under the authenticated caller's session.

## Where
- Pure-Dart UUIDv7 & conflict rules: `packages/altis_core/lib/src/sync/sync_contracts.dart`
- Sync worker & fault-injection tests: `packages/modules/altis_sync/`
- Server RPC migrations: `supabase/migrations/20261226000003_sync_push_batch_rpc.sql`, `supabase/migrations/20261226000004_rls_and_tenancy_hardening.sql`
