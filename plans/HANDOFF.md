# ALTIS Rolling Handoff

> Keep strictly under **8 KB**. Overwrite stale sections at the end of every multi-step session.

## Locked M01 Product Decisions
- **Pilot Club Discipline:** Multi-Discipline Strength & Conditioning / Hybrid Athletic Club (`rx`, `performance`, `foundations` scaling tiers).
- **Phase 1 Tenancy Posture:** Multi-club `club_id` + Supabase RLS schema from Day 1, paired with operator-provisioned single-club onboarding UX in `M01`.

## Active Milestone (`now`: 1 / 2 max)
- **`M01`** — Foundation, Multi-Tenant Auth & Polymorphic Core (`plans/milestones/M01-foundation-and-polymorphic-core.md`)

## Active Tasks (`now`: 1 / 3 max)
1. **`OPS-2`** (rank `180`, needs `DATA-2`, `SYNC-1`, `AUTH-1` satisfied) — Seed multi-group club & automated offline-to-Supabase smoke test

## Recently Completed
- **`CORE-1`** (`done`, `PR #1` merged `5ef44c9`, archived `plans/archive/2026-12/CORE-1.md`) — Pure-Dart polymorphic engine, entities (`toRowJson`), `ScalingResolver`, 97.4% coverage, `adversarial-review` PASS.
- **`OPS-1`** (`done`, `PR #2` merged `e033698`, archived `plans/archive/2026-12/OPS-1.md`) — Melos 8 workspace, boundary/coverage/doc gates, `.githooks/pre-commit`, and `.github/workflows/ci.yml`.
- **`DATA-1` & `DATA-2`** (`done`, `PR #3` merged `11b564b`, archived `plans/archive/2026-12/DATA-{1,2}.md`) — Forward-only migration `20261226000004_rls_and_tenancy_hardening.sql`, 44 pgTAP assertions, strict 0-ERROR/WARN/WARNING advisors CI gate (Supabase CLI pinned `3.8.0`).
- **`UI-1`** (`done`, `PR #4` merged `6ebac70`, archived `plans/archive/2026-12/UI-1.md`) — Finalized `AltisTokens`/`AltisTheme` (WCAG AA >=4.5:1, tabular numerals), added `AltisTierPill` & `AltisActionButton` (>=48dp/56dp), wired `flutter gen-l10n` (`AltisLocalizations`) into `altis_ui`, `altis_athlete`, and `altis_coach`, 7/7 widget/contrast/l10n tests.
- **`AUTH-1`** (`done`, `PR #5` merged `8c578cf`, archived `plans/archive/2026-12/AUTH-1.md`) — Hardened `SupabaseEnvConfig` (URL + JWT `service_role` claim check), added `ClubSessionContext.fromMembershipRows`, `SupabaseAuthRepository`, `SupabaseClubInviteGateway`, `AuthSessionController`, atomic `invite-member`/`accept-invite` Edge Functions, and `GetIt` DI wiring.
- **`SYNC-1`** (`done`, branch `feat/sync-1-drift-outbox-engine`, archived `plans/archive/2026-12/SYNC-1.md`) — Drift/SQLite `AltisLocalDatabase` (8 tables + WAL), `DriftOutboxStore`, `OutboxSyncWorker` (50-op cap, 2s→60s backoff, 4xx dead-letter quarantine, 401-safe), `SupabaseSyncTransport`, `WatermarkDeltaPuller`, atomic `GymFloorSetLogger` (<15ms), and SQLite restart/3x-storm fault-injection tests.

## Next Ready Queue (`next`)
- *(all remaining `M01` work is in `now`: `OPS-2`)*

## Last Verified Gate (`2026-12-26`, branch `feat/sync-1-drift-outbox-engine`)
- Local `melos run check` → PASS (45 files formatted, 0 changed, boundaries OK, `dart analyze --fatal-infos` 0 issues, 36/36 tests: `altis_core` 14/14, `altis_auth` 5/5, `altis_session` 1/1, `altis_sync` 5/5, `altis_ui` 7/7, `altis_athlete` 2/2, `altis_coach` 2/2)
- Local `melos run check_docs` → PASS (`HANDOFF.md` <8 KB, WIP caps 1/2 milestones & 1/3 tasks)
- Local `melos run coverage:core` → PASS (**97.4%**, `828/850` lines)
- Live CI `supabase_db` (`PR #5` / `main` `8c578cf`) → 3/3 green, **44/44 pgTAP** passed, 0 ERROR/WARN advisors.

## Exact Next Step
1. Merge `feat/sync-1-drift-outbox-engine` PR #6 into `main` once CI is 3/3 green.
2. Complete **`OPS-2`** (deterministic multi-group club seed & end-to-end offline-to-Supabase smoke test) to close Milestone **`M01`**!
