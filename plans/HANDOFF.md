# ALTIS Rolling Handoff

> Keep strictly under **8 KB**. Overwrite stale state at the end of every multi-step session.

## Locked M01 Product Decisions
- **Pilot Club Discipline:** Multi-Discipline Strength & Conditioning / Hybrid Athletic Club (`rx`, `performance`, `foundations` scaling tiers).
- **Phase 1 Tenancy Posture:** Multi-club `club_id` + Supabase RLS schema from Day 1, paired with operator-provisioned single-club onboarding UX in `M01`.

## Active Milestone (`now`: 1 / 2 max)
- **`M02`** — Coach Studio Programming & Group Publishing (`plans/milestones/M02-coach-studio-programming.md`)

## Active Tasks (`now`: 1 / 3 max)
- **`COACH-3`** (`plans/tasks/COACH-3.md`, rank `250`, `needs: [COACH-1, COACH-2, UI-2]`) — Build `altis_coach` Club Roster, Exercise Library & Polymorphic Weekly Block Builder UI.

## Upcoming `M02` Queue (`next`)
- **`COACH-4`** (`260`, `needs: [DATA-3, COACH-3]`) — Group Publishing flow & `M02` Publish-to-Drift E2E gate.

## Recently Completed
- **`UI-2`** (`done`, branch `feat/ui-2-coach-studio-ui-and-l10n`, archived `plans/archive/2026-12/UI-2.md`) — Extended `AltisTokens` (5 Program Category light/dark accents + shell breakpoints/rail dimensions) and `AltisTheme` (`AppBar`/`Divider`/`NavigationBar`/`NavigationRail` themes), added `AltisCategoryBadge`, `AltisBlockTypeChip`, `AltisInlineBanner`, and `AltisAdaptiveShell` (zero inline hex colors, zero hardcoded strings), expanded `app_en.arb` with Coach Studio navigation/roster/exercises/builder/publishing copy + ICU plurals, regenerated `AltisLocalizations`, updated `docs/` `code_refs`, and expanded `altis_ui` suite to **12/12** widget & WCAG AA contrast tests.
- **`DATA-3`** (`done`, `PR #10` `781f202`, archived `plans/archive/2026-12/DATA-3.md`) — Added `20261226000005_publish_program_week_rpc.sql`, `publish-program-week` Edge Function, hydrated `WatermarkDeltaPuller`, `ProgramPublishGateway`, **53/53 pgTAP**, and remediated all adversarial-review findings.
- **`COACH-2`** (`done`, `PR #9` `7d0af56`, archived `plans/archive/2026-12/COACH-2.md`) — Built `altis_programs` models, 10-block/7-prescription presets, RBAC, PostgREST repository, `ProgramBuilderController`, `coachDi` wiring, and 9/9 tests.
- **`COACH-1`** (`done`, `PR #8` `33ec2b4`, archived `plans/archive/2026-12/COACH-1.md`) — Decomposed `M02` (`210`–`260`); built `altis_club` models, RBAC, PostgREST repos, controllers, `coachDi` wiring, and 12/12 tests.

## Follow-Up Notes (From `DATA-3` Adversarial Review)
- Consider pagination (`Range` / composite `(updated_at, id)` cursor) and nested edit timestamp triggers before high-volume multi-club scale; align `WorkoutTemplate.requiresNonMedicalBoundary` (`altis_core`) with scaled `hold_breath` variants during `COACH-3`/`COACH-4`.

## Last Verified Gate (`2026-12-26`, branch `feat/ui-2-coach-studio-ui-and-l10n`)
- Local `melos run check` → PASS (62 files formatted, 0 changed, boundaries OK, `dart analyze --fatal-infos` 0 issues, **66/66 tests**: `altis_core` 14/14, `altis_auth` 5/5, `altis_club` 12/12, `altis_programs` 11/11, `altis_session` 2/2, `altis_sync` 6/6, `altis_ui` 12/12, `altis_athlete` 2/2, `altis_coach` 2/2)
- Local `melos run l10n` → PASS (clean typed `AltisLocalizations` bindings)
- Local `melos run check_docs` → PASS (`HANDOFF.md` <8 KB, WIP caps 1/2 milestones & 1/3 tasks)
- Local `melos run coverage:core` → PASS (**97.4%**, `828/850` lines)
- Live CI `supabase_db` (`PR #10` / `main` `781f202`) → **53/53 pgTAP**, 0 ERROR/WARN advisors, `smoke_offline_sync.sh` passed.

## Exact Next Step
1. Merge `feat/ui-2-coach-studio-ui-and-l10n` PR #11 into `main` once CI is green.
2. Execute **`COACH-3`** (`apps/altis_coach` Roster, Exercise Library & Polymorphic Weekly Block Builder UI over `AltisAdaptiveShell`, `altis_club`, `altis_programs`, and `AltisLocalizations`).
