# ALTIS Rolling Handoff

> Keep strictly under **8 KB**. Overwrite stale state at the end of every multi-step session.

## Locked M01 Product Decisions
- **Pilot Club Discipline:** Multi-Discipline Strength & Conditioning / Hybrid Athletic Club (`rx`, `performance`, `foundations` scaling tiers).
- **Phase 1 Tenancy Posture:** Multi-club `club_id` + Supabase RLS schema from Day 1, paired with operator-provisioned single-club onboarding UX in `M01`.

## Active Milestone (`now`: 1 / 2 max)
- **`M02`** — Coach Studio Programming & Group Publishing (`plans/milestones/M02-coach-studio-programming.md`)

## Active Tasks (`now`: 1 / 3 max)
- **`COACH-4`** (`plans/tasks/COACH-4.md`, rank `260`, `needs: [DATA-3, COACH-3]`) — Wire `altis_coach` Group Publishing flow (`publish-program-week`, `409 Conflict` recovery) & `M02` Publish-to-Drift E2E gate (`scripts/smoke_coach_publish.sh`).

## Recently Completed
- **`COACH-3`** (`done`, branch `feat/coach-3-studio-ui`, archived `plans/archive/2026-12/COACH-3.md`) — Wired `go_router` + `AltisAdaptiveShell` in `apps/altis_coach` (`/roster`, `/exercises`, `/programs`, `/programs/:programId/weeks/:weekId`), built Roster (group create/archive, inline `ScalingTier` switcher, role-gated invites), searchable Exercise Library (read-only Global Seed vs club CRUD), unified 7-day Polymorphic Block Builder (10 presets, 7 prescriptions, inline `scaling_variants`, live `ScalingResolver` preview, automatic `NonMedicalBoundaryBanner`, Group Coach scope gating), aligned scaled `hold_breath` non-medical boundary in `altis_core`/`altis_programs`, and added **7/7** `altis_coach` widget tests.
- **`UI-2`** (`done`, `PR #11` `ce8cdcf`, archived `plans/archive/2026-12/UI-2.md`) — Extended `AltisTokens`/`AltisTheme`, added `AltisCategoryBadge`, `AltisBlockTypeChip`, `AltisInlineBanner`, `AltisAdaptiveShell`, expanded `app_en.arb`, and **12/12** `altis_ui` tests.
- **`DATA-3`** (`done`, `PR #10` `781f202`, archived `plans/archive/2026-12/DATA-3.md`) — Atomic `publish_program_week` RPC, Edge Function, hydrated `WatermarkDeltaPuller`, `ProgramPublishGateway`, **53/53 pgTAP**, adversarial-review PASS.
- **`COACH-2`** (`done`, `PR #9` `7d0af56`, archived `plans/archive/2026-12/COACH-2.md`) — `altis_programs` models, 10-block/7-prescription presets, PostgREST repository, `ProgramBuilderController`.
- **`COACH-1`** (`done`, `PR #8` `33ec2b4`, archived `plans/archive/2026-12/COACH-1.md`) — `altis_club` models, RBAC, PostgREST repos, controllers.

## Follow-Up Notes
- Consider pagination (`Range` / composite `(updated_at, id)` cursor) and nested edit timestamp triggers before high-volume multi-club scale.
- Wire a Coach Studio sign-in screen when promoting past operator-provisioned dev tokens (or inside `COACH-4` / `M03` prep).

## Last Verified Gate (`2026-12-26`, branch `feat/coach-3-studio-ui`)
- Local `melos run check` → PASS (71 files formatted, 0 changed, boundaries OK, `dart analyze --fatal-infos` 0 issues, **72/72 tests**: `altis_core` 14/14, `altis_auth` 5/5, `altis_club` 12/12, `altis_programs` 12/12, `altis_session` 2/2, `altis_sync` 6/6, `altis_ui` 12/12, `altis_athlete` 2/2, `altis_coach` 7/7)
- Local `melos run coverage:core` → PASS (**97.1%**, `828/853` lines)
- Local `melos run check_docs` → PASS (`HANDOFF.md` <8 KB, WIP caps 1/2 milestones & 1/3 tasks)
- Live CI `supabase_db` (`PR #11` / `main` `ce8cdcf`) → 3/3 green, **53/53 pgTAP**, 0 ERROR/WARN advisors, `smoke_offline_sync.sh` passed.

## Exact Next Step
1. Merge `feat/coach-3-studio-ui` PR #12 into `main` once CI is green.
2. Execute **`COACH-4`** (wire `publish-program-week` + `409` conflict recovery into `altis_coach`, add `scripts/smoke_coach_publish.sh` to CI `supabase_db`, close `M02` and promote `M03`).
