# ALTIS Rolling Handoff

> Keep strictly under **8 KB**. Overwrite stale state at the end of every multi-step session.

## Locked M01 Product Decisions
- **Pilot Club Discipline:** Multi-Discipline Strength & Conditioning / Hybrid Athletic Club (`rx`, `performance`, `foundations` scaling tiers).
- **Phase 1 Tenancy Posture:** Multi-club `club_id` + Supabase RLS schema from Day 1, paired with operator-provisioned single-club onboarding UX in `M01`.

## Active Milestone (`now`: 1 / 2 max)
- **`M03`** — Offline-First Athlete Runner & Idempotent Sync (`plans/milestones/M03-offline-athlete-runner.md`)

## Active Tasks (`now`: 0 / 3 max)
- None yet — decompose `M03` into atomic tasks (`310`–`360`) on next session start after PR #13 merges.

## Recently Completed
- **`M02` (Closed)** (`PR #8`–`PR #13`, archived `plans/archive/2026-12/M02-coach-studio-programming.md`) — Delivered full Coach Studio roster, Exercise Library, polymorphic 7-day Block Builder, Group Publishing with optimistic concurrency (`409` Refresh & Retry), non-medical guards (`422`), and CI Publish-to-Drift `<3s` E2E verification.
- **`COACH-4`** (`done`, branch `feat/coach-4-group-publishing-and-e2e`, archived `plans/archive/2026-12/COACH-4.md`) — Added `ProgramBuilderController.publishActiveWeek` (wired via `coachDi`), `PublishWeekDialog`, `409 Conflict` Refresh & Retry + `422`/`403` banners in `WeekBuilderScreen`, ES256-safe `verify_jwt = false` for all 3 Edge Functions in `supabase/config.toml`, dual-mode `coach_publish_e2e_smoke_test.dart`, and `scripts/smoke_coach_publish.sh` wired into CI `supabase_db`.
- **`COACH-3`** (`done`, `PR #12` `d5735ab`, archived `plans/archive/2026-12/COACH-3.md`) — `go_router` + `AltisAdaptiveShell`, Roster, Exercise Library, 7-day Polymorphic Block Builder, 7/7 widget tests.
- **`UI-2`** (`done`, `PR #11` `ce8cdcf`, archived `plans/archive/2026-12/UI-2.md`) — Coach Studio `altis_ui` tokens/components & ARB catalog, 12/12 tests.
- **`DATA-3`** (`done`, `PR #10` `781f202`, archived `plans/archive/2026-12/DATA-3.md`) — Atomic `publish_program_week` RPC, Edge Function, hydrated `WatermarkDeltaPuller`, 53/53 pgTAP.

## Follow-Up Notes
- Consider pagination (`Range` / composite `(updated_at, id)` cursor) and nested edit timestamp triggers before high-volume multi-club scale.
- Wire app sign-in screens cleanly as part of `M03` / pilot onboarding prep.

## Last Verified Gate (`2026-12-26`, branch `feat/coach-4-group-publishing-and-e2e`)
- Local `melos run check` → PASS (73 files formatted, 0 changed, boundaries OK, `dart analyze --fatal-infos` 0 issues, **76/76 tests**: `altis_core` 14/14, `altis_auth` 5/5, `altis_club` 12/12, `altis_programs` 14/14, `altis_session` 2/2, `altis_sync` 6/6, `altis_ui` 12/12, `altis_athlete` 2/2, `altis_coach` 9/9)
- Local `melos run coverage:core` → PASS (**97.1%**, `828/853` lines)
- Local `melos run check_docs` → PASS (`HANDOFF.md` <8 KB, WIP caps 1/2 milestones & 0/3 tasks)
- Live CI `supabase_db` (`PR #13`) → runs 53/53 pgTAP, 0-WARN advisors, `smoke_offline_sync.sh`, and **`smoke_coach_publish.sh`** (5-day hybrid publish, `422`/`409`, `<3s` Drift pull, 0 cross-club reads).

## Exact Next Step
1. Confirm PR #13 CI is 3/3 green (including live `scripts/smoke_coach_publish.sh`) and merge into `main`.
2. Decompose **`M03`** (`plans/milestones/M03-offline-athlete-runner.md`) into atomic tasks (`310`–`360`) and start the first `now` task (athlete daily schedule, timers, ≤2-tap set logger, offline outbox crash recovery).
