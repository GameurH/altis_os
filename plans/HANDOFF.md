# ALTIS Rolling Handoff

> Keep strictly under **8 KB**. Overwrite stale state at the end of every multi-step session.

## Locked M01 Product Decisions
- **Pilot Club Discipline:** Multi-Discipline Strength & Conditioning / Hybrid Athletic Club (`rx`, `performance`, `foundations` scaling tiers).
- **Phase 1 Tenancy Posture:** Multi-club `club_id` + Supabase RLS schema from Day 1, paired with operator-provisioned single-club onboarding UX in `M01`.

## Active Milestone (`now`: 1 / 2 max)
- **`M02`** — Coach Studio Programming & Group Publishing (`plans/milestones/M02-coach-studio-programming.md`)

## Active Tasks (`now`: 1 / 3 max)
- **`COACH-2`** (`plans/tasks/COACH-2.md`, rank `220`, `needs: [COACH-1]`) — Build `altis_programs` polymorphic Program, Week & Block Builder authoring service.

## Upcoming `M02` Queue (`next`)
- **`DATA-3`** (`230`, `needs: [COACH-2]`) — `publish-program-week` Edge Function, atomic publish RPC & hydrated Drift delta pull.
- **`UI-2`** (`240`, `needs: [COACH-1]`) — Coach Studio `altis_ui` components & ARB localization catalog.
- **`COACH-3`** (`250`, `needs: [COACH-1, COACH-2, UI-2]`) — `altis_coach` Roster, Exercise Library & Polymorphic Weekly Block Builder UI.
- **`COACH-4`** (`260`, `needs: [DATA-3, COACH-3]`) — Group Publishing flow & `M02` Publish-to-Drift E2E gate.

## Recently Completed
- **`COACH-1`** (`done`, branch `feat/coach-1-club-groups-and-exercises`, archived `plans/archive/2026-12/COACH-1.md`) — Decomposed `M02` task cards (`210`–`260`); built `altis_club` models (`ClubProfile`, `TrainingGroupSummary`, `GroupMemberRecord`, `ExerciseCues`, `ExerciseItem`), `ClubPermissionPolicy`, PostgREST `ClubRosterRepository` & `ExerciseLibraryRepository` (safe Dart-side search filtering, `NOT_FOUND_OR_FORBIDDEN` empty-representation guard), `ClubWorkspaceController`, `ExerciseLibraryController`, wired `coachDi`, added `altis_club/test` to `scripts/check.sh`, and verified 12/12 new unit tests.
- **`M01`** (`done`, `PR #1`–`PR #7`, archived `plans/archive/2026-12/M01-foundation-and-polymorphic-core.md`) — All 8 foundation tasks completed (`CORE-1`, `OPS-1`, `DATA-1`, `DATA-2`, `UI-1`, `AUTH-1`, `SYNC-1`, `OPS-2`).

## Last Verified Gate (`2026-12-26`, branch `feat/coach-1-club-groups-and-exercises`)
- Local `melos run check` → PASS (51 files formatted, 0 changed, boundaries OK, `dart analyze --fatal-infos` 0 issues, 49/49 tests: `altis_core` 14/14, `altis_auth` 5/5, `altis_club` 12/12, `altis_session` 2/2, `altis_sync` 5/5, `altis_ui` 7/7, `altis_athlete` 2/2, `altis_coach` 2/2)
- Local `melos run check_docs` → PASS (`HANDOFF.md` <8 KB, WIP caps 1/2 milestones & 1/3 tasks)
- Local `melos run coverage:core` → PASS (**97.4%**, `828/850` lines)
- Live CI `supabase_db` (`main` `761479d` / `PR #7`) → 3/3 green, **44/44 pgTAP** passed, 0 ERROR/WARN advisors, live `scripts/smoke_offline_sync.sh` passed.

## Exact Next Step
1. Merge `feat/coach-1-club-groups-and-exercises` PR #8 into `main` once CI is 3/3 green.
2. Implement **`COACH-2`** (`packages/modules/altis_programs` polymorphic Program, Week & Block Builder authoring service).
