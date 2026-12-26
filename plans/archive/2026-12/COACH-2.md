---
title: Build altis_programs polymorphic Program, Week & Block Builder authoring service
area: COACH
status: done
rank: 220
needs:
  - COACH-1
milestone: M02
---

## Problem
Coaches need a cohesive authoring layer in `packages/modules/altis_programs` to create, edit, and validate multi-category programs, program weeks, daily workout templates, composable blocks, and typed prescriptions with inline scaling tiers without duplicating workouts across categories or training groups.

## Change
1. Implement `altis_programs` domain/wire models and PostgREST repositories for `programs`, `program_weeks`, `program_assignments`, `workout_templates`, `workout_blocks`, and `block_items` across all 5 `ProgramCategory` values, 10 `BlockType`s, and 7 `PrescriptionType`s.
2. Enforce optimistic concurrency (`version` guards), inline `scaling_variants` validation via `ScalingResolver`, Group Coach scope checks, and automatic `requires_non_medical_ack = true` on `mobility_recovery` programs and templates containing `mobility_flow` or `hold_breath` items.
3. Add authoring controllers wired into `coachDi` with unit tests covering all 5 categories, cross-tier overrides, and conflict/permission failures.

## Done when
- Coach can compose a 5-day multi-category week (Strength, Conditioning, Sport Skill, Mobility/Recovery, Hybrid) through one polymorphic builder service.
- Optimistic version mismatches return `ConflictFailure` without silently overwriting concurrent edits.
- Mobility/Recovery tracks automatically enforce `requires_non_medical_ack = true`.

## Verify
```bash
dart test packages/modules/altis_programs/test
melos run check
melos run check_docs
```
