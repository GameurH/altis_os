# ALTIS Plans Archive Index

Append one row per completed or killed milestone/task after moving its markdown file into `plans/archive/<YYYY-MM>/`.

| ID | Type | Outcome | Date | Key Commit / PR | Notes / Follow-up |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `CORE-1` | Task (`M01`) | `done` | `2026-12-26` | `PR #1` (`5ef44c9`) | Pure-Dart polymorphic engine, entities (`toRowJson` Postgres parity), `ScalingResolver`, 97.4% coverage, adversarial-review PASS. Unblocks `SYNC-1` (once `DATA-1` DB gate passes). |
| `OPS-1` | Task (`M01`) | `done` | `2026-12-26` | `PR #2` (`e033698`) | Melos 8 workspace, boundary/doc/coverage gates, pre-commit hook, and GitHub Actions CI (`docs_and_plans`, `flutter_and_dart`, `supabase_db`). |
| `DATA-1` | Task (`M01`) | `done` | `2026-12-26` | `PR #3` (`11b564b`) | 15-table polymorphic schema, composite `(club_id, id)` FKs, full non-partial FK indexes, exercise scope trigger, and hardened `sync_push_batch` RPC (with `athlete_benchmark`). |
| `DATA-2` | Task (`M01`) | `done` | `2026-12-26` | `PR #3` (`11b564b`) | Explicit DML RLS policies (0 `multiple_permissive_policies`), active-membership/role & hierarchy `private` helpers, safe `storage_club_role`, 44 pgTAP assertions, strict 0-WARN/ERROR advisors CI gate. |
| `UI-1` | Task (`M01`) | `done` | `2026-12-26` | `PR #4` (`6ebac70`) | Finalized `AltisTokens`/`AltisTheme` (WCAG AA >=4.5:1), added `AltisTierPill` & `AltisActionButton` (>=48dp/56dp), wired `flutter gen-l10n` (`AltisLocalizations`) into `altis_ui` and both apps, 7/7 widget/contrast tests. |
| `AUTH-1` | Task (`M01`) | `done` | `2026-12-26` | `PR #5` (`8c578cf`) | Hardened `SupabaseEnvConfig` (JWT `service_role` claim check), added `ClubSessionContext.fromMembershipRows`, `SupabaseAuthRepository`, `SupabaseClubInviteGateway`, `AuthSessionController`, atomic `invite-member`/`accept-invite` Edge Functions, and `GetIt` DI wiring. |
| `SYNC-1` | Task (`M01`) | `done` | `2026-12-26` | `PR #6` (`117bd9a`) | Drift/SQLite `AltisLocalDatabase` (8 tables + WAL), `DriftOutboxStore`, `OutboxSyncWorker` (50-op cap, 2s→60s backoff, 4xx dead-letter quarantine, 401-safe), `SupabaseSyncTransport`, `WatermarkDeltaPuller`, atomic `GymFloorSetLogger` (<15ms), and restart/3x-storm fault-injection tests. |
| `OPS-2` | Task (`M01`) | `done` | `2026-12-26` | `feat/ops-2-seed-and-offline-smoke` | Enriched `supabase/seed.sql` with `program_assignments`, added `offline_hybrid_smoke_test.dart` (2x replay, 0 duplicates, 0 cross-club reads) and `scripts/smoke_offline_sync.sh` wired into CI `supabase_db`. |
| `M01` | Milestone | `done` | `2026-12-26` | `PR #1`–`PR #7` | All 8 foundation tasks completed; 44/44 pgTAP, 97.4% `altis_core` coverage, 0 advisor warnings, live E2E offline-to-Supabase smoke test in CI. Promoted `M02` to `now`. |
| `COACH-1` | Task (`M02`) | `done` | `2026-12-26` | `feat/coach-1-club-groups-and-exercises` | Decomposed `M02` (`210`–`260`); implemented `altis_club` models, `ClubPermissionPolicy`, PostgREST repositories (safe Dart-side exercise search, empty-array `PATCH`/`DELETE` guard), `ClubWorkspaceController`, `ExerciseLibraryController`, `coachDi` wiring, and 12/12 tests. |
