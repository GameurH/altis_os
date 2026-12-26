# ALTIS Rolling Handoff

> Keep strictly under **8 KB**. Overwrite stale sections at the end of every multi-step session.

## Locked M01 Product Decisions
- **Pilot Club Discipline:** Multi-Discipline Strength & Conditioning / Hybrid Athletic Club (`rx`, `performance`, `foundations` scaling tiers).
- **Phase 1 Tenancy Posture:** Multi-club `club_id` + Supabase RLS schema from Day 1, paired with operator-provisioned single-club onboarding UX in `M01`.

## Active Milestone (`now`: 1 / 2 max)
- **`M01`** — Foundation, Multi-Tenant Auth & Polymorphic Core (`plans/milestones/M01-foundation-and-polymorphic-core.md`)

## Active Tasks (`now`: 1 / 3 max)
1. **`DATA-1`** (rank `120`) — Initial Postgres schema migrations (`clubs` → `athlete_benchmarks`, UUIDv7, JSONB `schema_v`, FK/RLS indexes) *(migration SQL authored; live Postgres verification runs via GitHub Actions `supabase_db` job)*

## Recently Completed
- **`CORE-1`** (`done`, `PR #1` merged `5ef44c9`, archived `plans/archive/2026-12/CORE-1.md`) — Pure-Dart polymorphic engine, entities (`toRowJson`), `ScalingResolver`, 97.4% coverage, `adversarial-review` PASS.
- **`OPS-1`** (`done`, branch `feat/ops-1-ci-workflow`, archived `plans/archive/2026-12/OPS-1.md`) — Melos 8 workspace, boundary/coverage/doc gates, `.githooks/pre-commit`, and `.github/workflows/ci.yml` (`docs_and_plans`, `flutter_and_dart`, `supabase_db`).

## Next Ready Queue (`next`)
- `DATA-2` (rank `140`, needs `DATA-1`) — RLS policies + pgTAP + zero-warning `supabase db advisors` hardening
- `UI-1` (rank `170`, needs `OPS-1` — **unblocked**) — Expand `altis_ui` timer faces, set rows, and widget/golden baseline
- `SYNC-1` (rank `160`, needs `CORE-1`, `DATA-1`) — Drift/SQLite local cache & Supabase `sync_push_batch` adapter
- `AUTH-1` (rank `150`, needs `OPS-1`, `DATA-2`) — Complete `invite-member` / `accept-invite` Edge Functions & auth context
- `OPS-2` (rank `180`, needs `DATA-2`, `SYNC-1`, `AUTH-1`) — Seed multi-group club & end-to-end offline-to-Supabase smoke test

## Last Verified Gate (`2026-12-26`, branch `feat/ops-1-ci-workflow`)
- `melos run check` → PASS (format, boundaries, `dart analyze --fatal-infos` 0 issues, 21/21 tests)
- `melos run check_docs` → PASS (docs templates, `code_refs`, WIP caps 1/2 milestones & 1/3 tasks, `HANDOFF.md` <8 KB)
- `melos run coverage:core` → PASS (**97.4%**, ≥90% gate)

## Exact Next Step
1. Review GitHub Actions CI run on `feat/ops-1-ci-workflow` PR (including live `supabase_db` output).
2. Remediate any `supabase db advisors` findings in `DATA-1`/`DATA-2` via a forward-only migration, then pull `UI-1` and `SYNC-1` into `now`.
