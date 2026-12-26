# ALTIS Rolling Handoff

> Keep strictly under **8 KB**. Overwrite stale sections at the end of every multi-step session.

## Locked M01 Product Decisions
- **Pilot Club Discipline:** Multi-Discipline Strength & Conditioning / Hybrid Athletic Club (`rx`, `performance`, `foundations` scaling tiers).
- **Phase 1 Tenancy Posture:** Multi-club `club_id` + Supabase RLS schema from Day 1, paired with operator-provisioned single-club onboarding UX in `M01`.

## Active Milestone (`now`: 1 / 2 max)
- **`M01`** — Foundation, Multi-Tenant Auth & Polymorphic Core (`plans/milestones/M01-foundation-and-polymorphic-core.md`)

## Active Tasks (`now`: 2 / 3 max)
1. **`AUTH-1`** (rank `150`, needs `OPS-1`, `DATA-2` satisfied) — Complete `invite-member` / `accept-invite` Edge Functions & `supabase_flutter` auth session provider
2. **`SYNC-1`** (rank `160`, needs `CORE-1`, `DATA-1` satisfied) — Drift/SQLite local cache tables backing `OutboxStore` and Supabase `sync_push_batch` adapter

## Recently Completed
- **`CORE-1`** (`done`, `PR #1` merged `5ef44c9`, archived `plans/archive/2026-12/CORE-1.md`) — Pure-Dart polymorphic engine, entities (`toRowJson`), `ScalingResolver`, 97.4% coverage, `adversarial-review` PASS.
- **`OPS-1`** (`done`, `PR #2` merged `e033698`, archived `plans/archive/2026-12/OPS-1.md`) — Melos 8 workspace, boundary/coverage/doc gates, `.githooks/pre-commit`, and `.github/workflows/ci.yml`.
- **`DATA-1` & `DATA-2`** (`done`, branch `feat/data-1-2-rls-hardening`, archived `plans/archive/2026-12/DATA-{1,2}.md`) — Forward-only migration `20261226000004_rls_and_tenancy_hardening.sql`, 44 pgTAP assertions, strict 0-ERROR/WARN/WARNING advisors CI gate (Supabase CLI pinned `3.8.0`).

## Next Ready Queue (`next`)
- `UI-1` (rank `170`, needs `OPS-1`) — Expand `altis_ui` timer faces, set rows, and widget/golden baseline
- `OPS-2` (rank `180`, needs `DATA-2`, `SYNC-1`, `AUTH-1`) — Seed multi-group club & end-to-end offline-to-Supabase smoke test

## Last Verified Gate (`2026-12-26`, branch `feat/data-1-2-rls-hardening`)
- Local `melos run check` → PASS (0 format, boundaries OK, `dart analyze --fatal-infos` 0 issues, 21/21 tests)
- Local `melos run check_docs` → PASS (`HANDOFF.md` <8 KB, WIP caps 1/2 milestones & 2/3 tasks)
- Local `melos run coverage:core` → PASS (**97.4%**)
- Live CI `supabase_db` (`PR #3`) → migrations + `seed.sql` applied on PG15, **44/44 pgTAP** passed, `supabase db advisors --local` reported `No issues found` (run `51981965870`); re-verifying full 3/3 green after pinning CLI `3.8.0`.

## Exact Next Step
1. Merge `feat/data-1-2-rls-hardening` PR #3 into `main` once CI is 3/3 green.
2. Start **`SYNC-1`** (Drift/SQLite local cache & `sync_push_batch` adapter) or **`AUTH-1`** (invite Edge Functions & Supabase Auth session context).
