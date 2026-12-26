---
title: Coach Studio Programming PRD
type: prd
status: active
updated: 2026-12-26
code_refs:
  - apps/altis_coach/lib/main.dart
  - apps/altis_coach/lib/app/router.dart
  - apps/altis_coach/lib/features/shared/coach_formatting.dart
  - apps/altis_coach/lib/features/roster/roster_screen.dart
  - apps/altis_coach/lib/features/exercises/exercise_library_screen.dart
  - apps/altis_coach/lib/features/programs/programs_screen.dart
  - apps/altis_coach/lib/features/programs/week_builder_screen.dart
  - apps/altis_coach/lib/features/programs/block_item_editor_dialog.dart
  - apps/altis_coach/lib/features/programs/publish_week_dialog.dart
  - apps/altis_coach/lib/features/programs/tier_preview_panel.dart
  - packages/modules/altis_programs/lib/altis_programs.dart
  - packages/modules/altis_programs/test/coach_publish_e2e_smoke_test.dart
  - scripts/smoke_coach_publish.sh
  - packages/modules/altis_programs/lib/src/program_models.dart
  - packages/modules/altis_programs/lib/src/program_repository.dart
  - packages/modules/altis_programs/lib/src/program_builder_controller.dart
  - packages/modules/altis_programs/lib/src/program_publish_gateway.dart
  - packages/modules/altis_club/lib/altis_club.dart
  - packages/modules/altis_club/lib/src/club_models.dart
  - packages/modules/altis_club/lib/src/club_repositories.dart
  - packages/modules/altis_club/lib/src/club_controllers.dart
  - supabase/functions/publish-program-week/index.ts
  - supabase/migrations/20261226000005_publish_program_week_rpc.sql
related:
  - docs/Context Brief.md
  - docs/architecture/Polymorphic Workout Engine.md
---

## Why
Coaches managing multiple training groups lose hours copying spreadsheets across skill levels and re-entering identical strength, conditioning, and mobility structures. Coach Studio (`altis_coach`) streamlines programming, tier scaling, and readiness triage into one fast workspace.

## What
Core capabilities for Club Owners, Head Coaches, and Group Coaches:
- **Club & Group Roster Management:** Operator-provisioned club onboarding over multi-club tenancy; create/archive Training Groups (`Competition Squad`, `Foundations Strength`, `Metabolic Engine`), assign coaches, and set athlete default scaling tiers (`rx`, `performance`, `foundations`).
- **Polymorphic Block Authoring:** Compose daily `WorkoutTemplate` sessions across all five program categories using typed blocks, timer configs, `%1RM` / RPE / interval / drill / hold prescriptions, and inline tier `scaling_variants`.
- **Group Publishing & Optimistic Concurrency:** Publish program weeks via `publish-program-week` Edge Function with version guards so concurrent coach edits never silently overwrite each other.
- **Readiness & Adherence Triage:** Surface missed sessions (≥2 in 7 days) and acute fatigue divergence (low readiness + high sRPE) from `group_adherence_7d` to guide coaching adjustments.

## Rules
- Authoring a mixed-modality session MUST never require navigating separate per-category builders.
- Mobility/Recovery tracks MUST automatically enforce `requires_non_medical_ack = true` and display coaching boundary copy.
- Coach Studio MUST respect Group Coach scope: Group Coaches edit only drafts/groups assigned to them and never view athletes outside their assigned groups.

## Where
- Coach Studio Flutter shell: `apps/altis_coach/`
- Program, club & analytics modules: `packages/modules/altis_programs/`, `packages/modules/altis_club/`, `packages/modules/altis_analytics/`
- Publishing Edge Function: `supabase/functions/publish-program-week/index.ts`
