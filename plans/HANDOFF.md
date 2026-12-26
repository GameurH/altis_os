# ALTIS Rolling Handoff

> Keep strictly under **8 KB**. Overwrite stale state at the end of every multi-step session.

## Locked M01 Product Decisions
- **Pilot Club Discipline:** Multi-Discipline Strength & Conditioning / Hybrid Athletic Club (`rx`, `performance`, `foundations` scaling tiers).
- **Phase 1 Tenancy Posture:** Multi-club `club_id` + Supabase RLS schema from Day 1, paired with operator-provisioned single-club onboarding UX in `M01`.

## Active Milestone (`now`: 1 / 2 max)
- **`M02`** — Coach Studio Programming & Group Publishing (`plans/milestones/M02-coach-studio-programming.md`)

## Active Tasks (`now`: 1 / 3 max)
- **`UI-2`** (`plans/tasks/UI-2.md`, rank `240`, `needs: [COACH-1]`) — Add Coach Studio `altis_ui` components and ARB localization catalog.

## Upcoming `M02` Queue (`next`)
- **`COACH-3`** (`250`, `needs: [COACH-1, COACH-2, UI-2]`) — `altis_coach` Roster, Exercise Library & Polymorphic Weekly Block Builder UI.
- **`COACH-4`** (`260`, `needs: [DATA-3, COACH-3]`) — Group Publishing flow & `M02` Publish-to-Drift E2E gate.

## Recently Completed
- **`DATA-3`** (`done`, branch `feat/data-3-publish-program-week-and-delta-pull`, archived `plans/archive/2026-12/DATA-3.md`) — Added `20261226000005_publish_program_week_rpc.sql` (`UNIQUE (club_id, program_id, group_id)`, dropped redundant `program_assignments_club_program_idx`, atomic `SECURITY INVOKER` `publish_program_week` RPC with `FOR UPDATE`/`40001`, archived/tier-key/nested `schema_v=1`/non-medical guards), completed `publish-program-week` Edge Function (auth-before-parse, caller-JWT RPC, `service_role` never leaked), upgraded `WatermarkDeltaPuller` + `AltisLocalDatabase.getCachedWorkoutTemplates` (hydrated nested blocks/items + category normalization + fixed-width UTC ISO watermarks + athlete-scoped benchmark key), added `ProgramPublishGateway` wired into `coachDi`, extended pgTAP to **53 assertions**, and remediated all HIGH/key MEDIUM/LOW findings from read-only `adversarial-review`.
- **`COACH-2`** (`done`, `PR #9` `7d0af56`, archived `plans/archive/2026-12/COACH-2.md`) — Built `altis_programs` models, 10-block/7-prescription presets, RBAC, PostgREST repository, `ProgramBuilderController`, `coachDi` wiring, and 9/9 tests.
- **`COACH-1`** (`done`, `PR #8` `33ec2b4`, archived `plans/archive/2026-12/COACH-1.md`) — Decomposed `M02` (`210`–`260`); built `altis_club` models, RBAC, PostgREST repos, controllers, `coachDi` wiring, and 12/12 tests.

## Follow-Up Notes (From `DATA-3` Adversarial Review)
- Consider pagination (`Range` / composite `(updated_at, id)` cursor) and nested edit timestamp triggers before high-volume multi-club scale; align `WorkoutTemplate.requiresNonMedicalBoundary` (`altis_core`) with scaled `hold_breath` variants during `COACH-3`/`COACH-4`.

## Last Verified Gate (`2026-12-26`, branch `feat/data-3-publish-program-week-and-delta-pull`)
- Local `melos run check` → PASS (58 files formatted, 0 changed, boundaries OK, `dart analyze --fatal-infos` 0 issues, **61/61 tests**: `altis_core` 14/14, `altis_auth` 5/5, `altis_club` 12/12, `altis_programs` 11/11, `altis_session` 2/2, `altis_sync` 6/6, `altis_ui` 7/7, `altis_athlete` 2/2, `altis_coach` 2/2)
- Local `melos run check_docs` → PASS (`HANDOFF.md` <8 KB, WIP caps 1/2 milestones & 1/3 tasks)
- Local `melos run coverage:core` → PASS (**97.4%**, `828/850` lines)
- Live CI `supabase_db` (`PR #9` / `main` `7d0af56`) → 3/3 green, **44/44 pgTAP** passed, 0 ERROR/WARN advisors, `smoke_offline_sync.sh` passed; `PR #10` verifies **53/53 pgTAP** live.

## Exact Next Step
1. Merge `feat/data-3-publish-program-week-and-delta-pull` PR #10 into `main` once CI is 3/3 green (including live **53/53 pgTAP** & 0-WARN advisors).
2. Execute **`UI-2`** (`packages/altis_ui` Coach Studio components & ARB localization catalog).
