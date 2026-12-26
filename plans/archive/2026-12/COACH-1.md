---
title: Build altis_club Club, Training Group roster & Exercise Library repositories and controllers
area: COACH
status: done
rank: 210
needs: []
milestone: M02
---

## Problem
Coach Studio (`altis_coach`) needs pure-Dart domain contracts, RBAC-aligned client guards, PostgREST repositories, and state controllers for Club profiles, Training Group rosters, inline Scaling Tier assignments, and the Exercise Library (read-only global seeds plus club-owned CRUD) before any program authoring or UI screens can be built.

## Change
1. Expand `packages/modules/altis_club` with `ClubProfile`, `TrainingGroupSummary`, `GroupMemberRecord`, `ExerciseCues`, and `ExerciseItem` mirroring Postgres `clubs`, `training_groups`, `group_memberships`, and `exercises` (`schema_v: 1` validation and safe Storage media path checks).
2. Add `ClubPermissionPolicy` mirroring Postgres `004_rls_and_tenancy_hardening.sql` (defense-in-depth over RLS; blocks Group Coaches from editing groups, coaches, or uncoached athletes, and blocks editing global seed exercises).
3. Implement `ClubRosterRepository` (`SupabaseClubRosterRepository`) and `ExerciseLibraryRepository` (`SupabaseExerciseLibraryRepository`) over `SupabaseHttpTransport` with safe Dart-side exercise search filtering and empty-representation rejection on `PATCH`/`DELETE`.
4. Add `ClubWorkspaceController` and `ExerciseLibraryController`, wire them into `apps/altis_coach/lib/app/di.dart`, add `altis_club/test` to `scripts/check.sh`, and write comprehensive pure-Dart unit tests.

## Done when
- All `altis_club` models round-trip cleanly with Postgres wire formats and reject malformed `schema_v`, empty `tiers`, invalid units, and unsafe media paths.
- Repositories enforce `club_id` scoping, map HTTP status codes cleanly, treat `200 []` on `PATCH`/`DELETE` as `NOT_FOUND_OR_FORBIDDEN`, and filter search queries safely in Dart without PostgREST filter injection.
- `ClubWorkspaceController` and `ExerciseLibraryController` enforce `club_owner`, `head_coach`, `group_coach`, and `athlete` boundaries and are registered in `coachDi`.

## Verify
```bash
dart test packages/modules/altis_club/test
melos run check
melos run check_docs
```
