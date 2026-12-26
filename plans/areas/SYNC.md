---
title: SYNC — Drift Local Cache & Idempotent Outbox Sync
area: SYNC
owner_packages:
  - packages/modules/altis_sync
---

Owns on-device Drift/SQLite persistence, transactional `sync_outbox` queuing, `sync_push_batch` Supabase RPC adapter, watermark delta pulls, exponential backoff, dead-letter quarantine, and fault-injection tests.
