# ALTIS Rolling Handoff

> Keep strictly under **8 KB**. Overwrite stale state at the end of every multi-step session.

## Locked M01 Product Decisions
- **Pilot Club Discipline:** Multi-Discipline Strength & Conditioning / Hybrid Athletic Club (`rx`, `performance`, `foundations` scaling tiers).
- **Phase 1 Tenancy Posture:** Multi-club `club_id` + Supabase RLS schema from Day 1, paired with operator-provisioned single-club onboarding UX in `M01`.

## Active Milestone (`now`: 1 / 2 max)
- **`M02`** — Coach Studio Programming & Group Publishing (`plans/milestones/M02-coach-studio-programming.md`)

## Active Tasks (`now`: 1 / 3 max)
- **`DATA-3`** (`plans/tasks/DATA-3.md`, rank `230`, `needs: [COACH-2]`) — Implement `publish-program-week` Edge Function, atomic publish RPC & hydrated Drift delta pull.

## Upcoming `M02` Queue (`next`)
- **`UI-2`** (`240`, `needs: [COACH-1]`) — Coach Studio `altis_ui` components & ARB localization catalog.
- **`COACH-3`** (`250`, `needs: [COACH-1, COACH-2, UI-2]`) — `altis_coach` Roster, Exercise Library & Polymorphic Weekly Block Builder UI.
- **`COACH-4`** (`260`, `needs: [DATA-3, COACH-3]`) — Group Publishing flow & `M02` Publish-to-Drift E2E gate.

## Recently Completed
- **`COACH-2`** (`done`, branch `feat/coach-2-program-authoring`, archived `plans/archive/2026-12/COACH-2.md`) — Implemented `altis_programs` models (`ProgramStatus`, `ProgramTrackSummary`, `ProgramWeek`, `ProgramAssignment`, `ProgramWeekAggregate`), `ProgramBlockPreset` (all 10 `BlockType`s & 7 `PrescriptionType`s), `ProgramPermissionPolicy`, `SupabaseProgramAuthoringRepository` (optimistic `version` conflict disambiguation, eager `scaling_variants` validation, category injection), `ProgramBuilderController` (5-day multi-category week authoring, live `ScalingResolver` preview, role-safe non-medical ack upgrade), `coachDi` wiring, `scripts/check.sh` hook, and 9/9 unit tests.
- **`COACH-1`** (`done`, `PR #8` `33ec2b4`, archived `plans/archive/2026-12/COACH-1.md`) — Decomposed `M02` (`210`–`260`); built `altis_club` models, RBAC, PostgREST repos, controllers, `coachDi` wiring, and 12/12 unit tests.
- **`M01`** (`done`, `PR #1`–`PR #7`, archived `plans/archive/2026-12/M01-foundation-and-polymorphic-core.md`) — All 8 foundation tasks completed.

## Last Verified Gate (`2026-12-26`, branch `feat/coach-2-program-authoring`)
- Local `melos run check` → PASS (57 files formatted, 0 changed, boundaries OK, `dart analyze --fatal-infos` 0 issues, **58/58 tests**: `altis_core` 14/14, `altis_auth` 5/5, `altis_club` 12/12, `altis_programs` 9/9, `altis_session` 2/2, `altis_sync` 5/5, `altis_ui` 7/7, `altis_athlete` 2/2, `altis_coach` 2/2)
- Local `melos run check_docs` → PASS (`HANDOFF.md` <8 KB, WIP caps 1/2 milestones & 1/3 tasks)
- Local `melos run coverage:core` → PASS (**97.4%**, `828/850` lines)
- Live CI `supabase_db` (`PR #8` / `main` `33ec2b4`) → 3/3 green, **44/44 pgTAP** passed, 0 ERROR/WARN advisors, live `scripts/smoke_offline_sync.sh` passed.

## Exact Next Step
1. Merge `feat/coach-2-program-authoring` PR #9 into `main` once CI is 3/3 green.
2. Execute **`DATA-3`** (`publish-program-week` Edge Function, atomic publish RPC & hydrated Drift delta pull).
