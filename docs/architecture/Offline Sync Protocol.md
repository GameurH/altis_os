---
title: Offline Sync Protocol
type: guide
status: active
updated: 2026-12-26
code_refs:
  - packages/altis_core/lib/src/sync/sync_contracts.dart
  - packages/modules/altis_sync/lib/altis_sync.dart
  - supabase/migrations/20261226000003_sync_push_batch_rpc.sql
related:
  - docs/adrs/002-offline-first-supabase-sync.md
  - docs/architecture/Tenancy and RLS Model.md
---

## Why
Gym-floor logging must survive zero connectivity, app backgrounding, and abrupt OS termination without dropping sets or producing duplicate records during flaky cellular reconnect storms.

## What
ALTIS implements a deterministic 3-stage offline-first loop:
1. **Local Atomic Commit:** `GymFloorSetLogger` mints an RFC 9562 time-ordered UUIDv7 ID and deterministic `idempotency_key` (`<session_id>:<block_item_id>:<set_index>`), writing both the local row and a `sync_outbox` record inside one SQLite transaction.
2. **Idempotent Batch Push:** `OutboxSyncWorker` sends up to 50 queued operations to Postgres `public.sync_push_batch(jsonb)` (`SECURITY INVOKER`).
   - `set_logs` deduplicate via `ON CONFLICT (idempotency_key)` using `client_updated_at` LWW guard.
   - `workout_sessions` enforce monotonic status transitions (`completed`/`abandoned` never revert to `in_progress`).
3. **Watermark Delta Pull & Retry Policy:** After push acknowledgment, clients pull rows with `updated_at > last_pulled_at` scoped to their club and assigned groups. Transient transport errors back off exponentially (2s → 60s cap); permanent 4xx rejections quarantine into a dead-letter store so subsequent sets continue syncing.

## Rules
- Never call Supabase directly from active workout-runner tap handlers; always write through `OutboxStore`.
- Every offline-creatable record MUST use `UuidV7.generate()` so Postgres primary-key inserts preserve B-tree locality.
- Never upgrade `public.sync_push_batch` to `SECURITY DEFINER`; RLS must evaluate under the authenticated caller's session.

## Where
- Pure-Dart UUIDv7 & conflict rules: `packages/altis_core/lib/src/sync/sync_contracts.dart`
- Sync worker & fault-injection tests: `packages/modules/altis_sync/`
- Server RPC migration: `supabase/migrations/20261226000003_sync_push_batch_rpc.sql`
