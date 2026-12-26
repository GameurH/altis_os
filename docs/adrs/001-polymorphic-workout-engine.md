---
title: ADR-001 Polymorphic Workout Engine
type: adr
status: active
updated: 2026-12-26
code_refs:
  - packages/altis_core/lib/src/engine/prescription.dart
  - packages/altis_core/lib/src/engine/metric_result.dart
  - packages/altis_core/lib/src/engine/timer_config.dart
  - supabase/migrations/20261226000001_initial_schema.sql
related:
  - docs/architecture/Polymorphic Workout Engine.md
  - docs/Glossary.md
---

## Why
Multi-discipline athletic clubs program Strength/Hypertrophy, Conditioning/HIIT, Sport-Specific/Skill, Mobility/Recovery, and Periodized/Hybrid sessions—often inside the same daily workout. Separate per-category relational tables fracture the Coach Studio builder, complicate offline Drift schemas, and prevent mixed-modality sessions from sharing one execution runner and analytics pipeline.

## What
ALTIS represents every training modality through three composable polymorphic primitives:
1. `workout_blocks` carrying a constrained `block_type` enum (`straight_sets`, `superset`, `circuit`, `emom`, `amrap`, `for_time`, `interval`, `skill_drill`, `mobility_flow`, `benchmark_test`) and versioned `timer_config` JSONB.
2. `block_items` carrying `prescription_type`, versioned `prescription` JSONB (`schema_v`), and tier-keyed `scaling_variants` JSONB (`rx`, `performance`, `foundations`).
3. `set_logs` carrying `result_type` and versioned `metrics` JSONB (`schema_v`).

In Dart, `packages/altis_core` mirrors these payloads as exhaustive `sealed` class hierarchies (`Prescription`, `MetricResult`, `BlockTimerConfig`).

## Rules
- Never create category-specific workout tables (`strength_workouts`, `hiit_workouts`, `mobility_workouts`).
- Every polymorphic JSONB column MUST embed `schema_v` enforced by a Postgres `CHECK` constraint and verified by Dart `fromJson` codecs.
- Breaking payload changes require incrementing `schema_v` and supporting dual-read migration in `altis_core`.
- Programs with `category = 'mobility_recovery'` MUST enforce `requires_non_medical_ack = true` at the Postgres constraint layer.

## Where
- Pure-Dart sealed unions & codecs: `packages/altis_core/lib/src/engine/`
- Unit tests covering all 5 categories: `packages/altis_core/test/polymorphic_engine_test.dart`
- Postgres tables & `CHECK` constraints: `supabase/migrations/20261226000001_initial_schema.sql`
