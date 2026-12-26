---
title: ADR-002 Offline-First Gym-Floor Execution & Idempotent Supabase Sync
type: adr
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
related:
  - docs/architecture/Offline Sync Protocol.md
  - docs/adrs/003-rls-multi-tenant-isolation.md
---

## Why
Weight rooms, subterranean training facilities, and outdoor turf fields routinely suffer dead zones and flaky cellular handoffs. If athlete set logging or rest timers wait on network round-trips to Supabase, athletes lose logged sets, experience UI stalls, and abandon the app on the gym floor.

## What
ALTIS adopts a local-first write path with idempotent background synchronization:
- **Client-Generated UUIDv7 Primary Keys:** Offline sessions and set logs mint RFC 9562 time-ordered UUIDv7 IDs in `altis_core`, preventing PK collisions offline and avoiding Postgres B-tree index fragmentation online.
- **Transactional Outbox:** Every gym-floor write commits locally into Drift/SQLite and enqueues an `OutboxOperation` with a deterministic `idempotency_key` (`<session_id>:<block_item_id>:<set_index>`).
- **Idempotent Batch Push RPC:** `altis_sync` flushes batches of up to 50 operations to Postgres `public.sync_push_batch(jsonb)` (`SECURITY INVOKER`), which deduplicates via `ON CONFLICT (idempotency_key)` and enforces monotonic session status transitions (`completed`/`abandoned` never regress to `in_progress`).
- **Watermark Delta Pull:** Published programs and templates pull incrementally by `updated_at > last_pulled_at`; Coach Studio edits protect against concurrent overwrites via `version` optimistic locking.

## Rules
- Active workout execution, timer ticks, and set logging MUST write locally first and NEVER await network I/O on the UI path.
- `public.sync_push_batch` MUST remain `SECURITY INVOKER` so Postgres RLS applies identically to batched mutations and single-row API calls.
- Transient sync failures back off exponentially (2s → 60s cap); permanent 4xx schema/auth errors quarantine to a local dead-letter table without blocking newer operations.

## Where
- UUIDv7, `OutboxOperation` & conflict resolver: `packages/altis_core/lib/src/sync/sync_contracts.dart`
- Outbox worker & fault-injection tests: `packages/modules/altis_sync/`
- Server-side idempotent batch RPC: `supabase/migrations/20261226000003_sync_push_batch_rpc.sql`
