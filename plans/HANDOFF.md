# ALTIS Rolling Handoff

> Keep strictly under **8 KB**. Overwrite stale sections at the end of every multi-step session.

## Locked M01 Product Decisions
- **Pilot Club Discipline:** Multi-Discipline Strength & Conditioning / Hybrid Athletic Club (`rx`, `performance`, `foundations` scaling tiers).
- **Phase 1 Tenancy Posture:** Multi-club `club_id` + Supabase RLS schema from Day 1, paired with operator-provisioned single-club onboarding UX in `M01`.

## Active Milestone (`now`: 1 / 2 max)
- **`M01`** — Foundation, Multi-Tenant Auth & Polymorphic Core (`plans/milestones/M01-foundation-and-polymorphic-core.md`)

## Active Tasks (`now`: 3 / 3 max)
1. **`OPS-1`** (rank `110`) — Melos 8 workspace, package boundaries & unified `check` / `check_docs` gate *(initial scaffold landed; verify CI & Drift/Supabase codegen hooks)*
2. **`DATA-1`** (rank `120`) — Initial Postgres schema migrations (`clubs` → `athlete_benchmarks`, UUIDv7, JSONB `schema_v`, FK/RLS indexes) *(migration SQL authored; verify against live local `supabase db reset --local`)*
3. **`CORE-1`** (rank `130`) — Pure-Dart polymorphic block, prescription & metric union engine in `altis_core` *(core codecs + `%1RM` calculator + UUIDv7 tests landed; expand scaling-variant merge helpers)*

## Next Ready Queue (`next`)
- `DATA-2` (rank `140`, needs `DATA-1`) — RLS policies + pgTAP verification on local Supabase instance
- `AUTH-1` (rank `150`, needs `OPS-1`, `DATA-2`) — Complete `invite-member` / `accept-invite` Edge Functions & `supabase_flutter` auth session provider
- `SYNC-1` (rank `160`, needs `CORE-1`, `DATA-1`) — Implement Drift/SQLite schema tables backing `OutboxStore` and Supabase `sync_push_batch` adapter
- `UI-1` (rank `170`, needs `OPS-1`) — Expand `altis_ui` timer faces, set rows, and golden test baseline
- `OPS-2` (rank `180`, needs `DATA-2`, `SYNC-1`, `AUTH-1`) — Seed multi-group club & automated offline-to-Supabase smoke test

## Last Verified Gate (`2026-12-26`)
- `melos bootstrap` → 11 packages bootstrapped (`SUCCESS`)
- `melos run check` → 30 files formatted (`0 changed`), package & `.claude/skills` symlink boundaries `OK`, `dart analyze --fatal-infos` (`No issues found!`), 15/15 unit & widget tests passed
- `melos run check_docs` → `docs/` templates, `code_refs`, 300-line cap, `plans/` WIP caps (1/2 milestones, 3/3 tasks), and `HANDOFF.md` (<8 KB) verified

## Open Blockers / Environment Notes
- Local Docker / Supabase CLI are not active in this remote VM; run `supabase start && supabase db reset --local && supabase test db && supabase db advisors --local` on a Docker-enabled workstation or CI runner to complete live Postgres verification for `DATA-1` and `DATA-2`.

## Exact Next Step
1. Verify `melos run check` and `melos run check_docs` remain green after every change.
2. Complete `CORE-1` scaling-variant resolver and transition `CORE-1` → `done` (archive) before pulling `SYNC-1` into `now`.
