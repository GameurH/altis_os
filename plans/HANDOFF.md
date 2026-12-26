# ALTIS Rolling Handoff

> Keep strictly under **8 KB**. Overwrite stale sections at the end of every multi-step session.

## Locked M01 Product Decisions
- **Pilot Club Discipline:** Multi-Discipline Strength & Conditioning / Hybrid Athletic Club (`rx`, `performance`, `foundations` scaling tiers).
- **Phase 1 Tenancy Posture:** Multi-club `club_id` + Supabase RLS schema from Day 1, paired with operator-provisioned single-club onboarding UX in `M01`.

## Active Milestone (`now`: 1 / 2 max)
- **`M02`** — Coach Studio Programming & Group Publishing (`plans/milestones/M02-coach-studio-programming.md`)

## Active Tasks (`now`: 0 / 3 max)
- *(none yet — decompose `M02` task cards ranked `210+` using `product-spec` skill)*

## Recently Completed — Milestone `M01` Archived!
- **`M01`** (`done`, `PR #1`–`PR #7`, archived `plans/archive/2026-12/M01-foundation-and-polymorphic-core.md`) — All 8 foundation tasks completed:
  - **`CORE-1`** (`PR #1` `5ef44c9`) — Pure-Dart polymorphic engine, entities, `ScalingResolver`, **97.4%** coverage.
  - **`OPS-1`** (`PR #2` `e033698`) — Melos 8 workspace, boundary/coverage/doc gates, pre-commit hook, GitHub Actions CI.
  - **`DATA-1` & `DATA-2`** (`PR #3` `11b564b`) — 15-table polymorphic schema, composite tenant FKs, RLS hardening, **44/44 pgTAP** assertions, 0 advisor warnings.
  - **`UI-1`** (`PR #4` `6ebac70`) — `AltisTokens`/`AltisTheme` (WCAG AA >=4.5:1), `AltisTierPill`, `AltisActionButton`, `flutter gen-l10n` (`AltisLocalizations`).
  - **`AUTH-1`** (`PR #5` `8c578cf`) — `SupabaseEnvConfig` (JWT `service_role` guard), `ClubSessionContext`, `AuthSessionController`, atomic `invite-member`/`accept-invite` Edge Functions, `GetIt` DI wiring.
  - **`SYNC-1`** (`PR #6` `117bd9a`) — Drift/SQLite `AltisLocalDatabase` (8 tables + WAL), `DriftOutboxStore`, `OutboxSyncWorker` (50-op cap, 2s→60s backoff, 4xx quarantine, 401-safe), `SupabaseSyncTransport`, `WatermarkDeltaPuller`, atomic `GymFloorSetLogger` (<15ms).
  - **`OPS-2`** (branch `feat/ops-2-seed-and-offline-smoke`, archived `plans/archive/2026-12/OPS-2.md`) — Enriched `supabase/seed.sql` (`program_assignments` across all 3 Apex Hybrid groups), `offline_hybrid_smoke_test.dart` (2× replay, 0 duplicates, 0 cross-club reads), and `scripts/smoke_offline_sync.sh` wired into CI `supabase_db`.

## Last Verified Gate (`2026-12-26`, branch `feat/ops-2-seed-and-offline-smoke`)
- Local `melos run check` → PASS (46 files formatted, 0 changed, boundaries OK, `dart analyze --fatal-infos` 0 issues, 37/37 tests: `altis_core` 14/14, `altis_auth` 5/5, `altis_session` 2/2, `altis_sync` 5/5, `altis_ui` 7/7, `altis_athlete` 2/2, `altis_coach` 2/2)
- Local `melos run check_docs` → PASS (`HANDOFF.md` <8 KB, WIP caps 1/2 milestones & 0/3 tasks)
- Local `melos run coverage:core` → PASS (**97.4%**, `828/850` lines)
- Live CI `supabase_db` (`PR #6` / `main` `117bd9a`) → 3/3 green, **44/44 pgTAP** passed, 0 ERROR/WARN advisors; `PR #7` adds live `scripts/smoke_offline_sync.sh` verification.

## Exact Next Step
1. Merge `feat/ops-2-seed-and-offline-smoke` PR #7 into `main` once CI is 3/3 green (including live `scripts/smoke_offline_sync.sh`).
2. Decompose **`M02`** task cards (`210+` ranks) for Coach Studio Programming & Group Publishing (`altis_coach`, `altis_programs`, `altis_club`, `publish-program-week`).
