---
name: offline-sync
description: Modify Drift/SQLite local tables, sync_outbox queuing, idempotent Supabase sync_push_batch transport, conflict resolution, or offline media caching.
---

# `offline-sync` Skill

## When to Use
Invoke when editing `packages/modules/altis_sync`, `packages/modules/altis_session`, `packages/modules/altis_media`, or `public.sync_push_batch`.

## Procedure
1. **Local-Write-First Invariant:** Commit every athlete gym-floor mutation to local Drift/SQLite + `sync_outbox` inside a single local transaction before returning to the UI.
2. **UUIDv7 & Deterministic Idempotency:** Mint offline PKs with `UuidV7.generate()` and construct deterministic `idempotency_key` strings (`<session_id>:<block_item_id>:<set_index>`) so retry storms never duplicate rows.
3. **Conflict Policy:**
   - `set_logs`: idempotent upsert by `idempotency_key` guarded by `client_updated_at >= existing.client_updated_at`.
   - `workout_sessions`: monotonic status (`completed`/`abandoned` never regress to `in_progress`).
   - Coach `workout_templates`: optimistic locking via `version` integer.
4. **Backoff & Dead-Letter Quarantine:** Retry transient network/5xx errors with exponential backoff (2s → 60s cap); quarantine permanent 4xx rejections to `sync_dead_letter` without stalling valid entries.
5. **Fault-Injection Tests:** Verify airplane-mode logging, mid-workout restart recovery, and 3× retry storms produce 0 lost sets and 0 duplicates, then run `melos run check`.
