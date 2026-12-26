# ALTIS Rolling Handoff

> Keep strictly under **8 KB**. Overwrite stale state at the end of every multi-step session.

## Locked M01 Product Decisions
- **Pilot Club Discipline:** Multi-Discipline Strength & Conditioning / Hybrid Athletic Club (`rx`, `performance`, `foundations` scaling tiers).
- **Phase 1 Tenancy Posture:** Multi-club `club_id` + Supabase RLS schema from Day 1, paired with operator-provisioned single-club onboarding UX in `M01`.

## Active Milestone (`now`: 1 / 2 max)
- **`M03`** — Offline-First Athlete Runner & Idempotent Sync (`plans/milestones/M03-offline-athlete-runner.md`)

## Active Tasks (`now`: 0 / 3 max)
- None yet — decompose `M03` into atomic tasks (`310`–`360`) on next session start after PR #14 merges.

## Supabase Cloud Provisioning (`lnsjlgptyygmaermcxsk`)
- **URL:** `https://lnsjlgptyygmaermcxsk.supabase.co` (region `eu-west-1`, Postgres `17.12`, `ACTIVE_HEALTHY`).
- **Migrations (`001`–`006`):** Schema, RLS/storage, `sync_push_batch`, tenancy hardening, `publish_program_week` RPC + assignment unique constraint, and explicit least-privilege Data API grants (`20261226000006_data_api_grants.sql`; `anon` has zero table DML).
- **Edge Functions (`verify_jwt: false`, self-verified JWTs):** `invite-member`, `accept-invite`, `publish-program-week` (`ACTIVE`).
- **Seed & Demo Accounts:** `Apex Hybrid Athletic Club` seeded (3 groups, 4 global exercises, 2 programs, 1 week, 1 template, 3 blocks, 3 items, 3 assignments). Confirmed accounts: `coach@altis.club` (`club_owner`, `coach`/`rx`) and `athlete@altis.club` (`athlete`, `athlete`/`performance`).
- **Security Advisor:** 0 schema/RLS/grant WARNs; 1 Auth dashboard WARN (`auth_leaked_password_protection` disabled).

## Recently Completed
- **`PR #14` (`feat/auth-2-cloud-signin`, open)** — Added forward-only `20261226000006_data_api_grants.sql`, `signInWithPassword` in `altis_auth` (`SupabaseAuthRepository` + `AuthSessionController`), ARB auth labels (`altis_ui`), and Coach Studio `_SignInDialog` + shell Sign In / Sign Out actions (`apps/altis_coach`).
- **`M02` (Closed)** (`PR #8`–`PR #13`, archived `plans/archive/2026-12/M02-coach-studio-programming.md`) — Delivered full Coach Studio roster, Exercise Library, polymorphic 7-day Block Builder, Group Publishing (`409` Refresh & Retry, `422` non-medical guards), and CI Publish-to-Drift `<3s` E2E verification.
- **`COACH-4`** (`done`, `PR #13` `8ecd6d3`, archived `plans/archive/2026-12/COACH-4.md`) — Group publishing UI, ES256-safe Edge Function config, and live `smoke_coach_publish.sh` CI gate.

## Follow-Up Notes
- Enable Leaked Password Protection in Supabase Cloud Auth dashboard settings.
- Consider pagination (`Range` / composite `(updated_at, id)` cursor) and nested edit timestamp triggers before high-volume multi-club scale.
- Wire athlete app sign-in screen alongside `M03` runner screens.

## Last Verified Gate (`2026-12-26`, branch `feat/auth-2-cloud-signin`)
- Live Cloud smoke check → PASS (Coach login `200`, `clubs`/`training_groups`/`programs`/`club_memberships` `200`, Athlete RLS-scoped `programs` `200`, Anon `clubs` `401`, unauthenticated `publish-program-week` `401`)
- Local `melos run l10n`, `melos run coverage:core`, `melos run check`, `melos run check_docs` → run before opening PR #14.

## Exact Next Step
1. Review & merge PR #14 (`feat/auth-2-cloud-signin`) into `main`.
2. Decompose **`M03`** (`plans/milestones/M03-offline-athlete-runner.md`) into atomic tasks (`310`–`360`) and start the first `now` task (athlete daily schedule, timers, <=2-tap set logger, offline outbox crash recovery).
