---
title: Polymorphic Workout Engine
type: guide
status: active
updated: 2026-12-26
code_refs:
  - packages/altis_core/lib/src/domain/entities.dart
  - packages/altis_core/lib/src/engine/prescription.dart
  - packages/altis_core/lib/src/engine/metric_result.dart
  - packages/altis_core/lib/src/engine/scaling_resolver.dart
  - packages/altis_core/lib/src/engine/timer_config.dart
  - packages/altis_core/lib/src/engine/load_calculator.dart
related:
  - docs/adrs/001-polymorphic-workout-engine.md
  - docs/Glossary.md
---

## Why
Athletic clubs routinely combine barbell strength waves, ergometer EMOMs, acceleration drills, and hip/thoracic mobility in one session. A single polymorphic engine avoids redundant category schemas and ensures every workout shares uniform authoring, scaling, execution, and analytics mechanics.

## What
A `WorkoutTemplate` contains ordered `WorkoutBlock` records, each containing ordered `BlockItem` entries:
- **Block Types:** `straight_sets`, `superset`, `circuit`, `emom`, `amrap`, `for_time`, `interval`, `skill_drill`, `mobility_flow`, `benchmark_test`.
- **Timer Configs (`timer_config` JSONB):** `RestCountdownTimer`, `EmomTimer`, `AmrapTimer`, `ForTimeTimer`, `IntervalTimer`.
- **Prescriptions (`prescription` JSONB):** `LoadRepsPrescription`, `Pct1RmPrescription`, `RpeRirPrescription`, `TimeIntervalPrescription`, `DistancePacePrescription`, `HoldBreathPrescription`, `DrillQualityPrescription`.
- **Scaling Variants (`scaling_variants` & `scaling_overrides` JSONB):** Versioned (`schema_v: 1`) overrides keyed by tier (`rx`, `performance`, `foundations`) validated eagerly at parse time and resolved via `ScalingResolver` (supporting both field patches and cross-type prescription switches such as `pct_1rm` → `rpe_rir`).
- **Logged Results (`set_logs.metrics` JSONB):** `StrengthSetResult`, `ConditioningRoundResult`, `DistanceSplitResult`, `SkillDrillResult`, `MobilityHoldResult`.
- **Auto-Load Calculation:** `LoadCalculator.targetLoadFromPct1Rm` multiplies `athlete_benchmarks` 1RM by `pct_1rm` and `program_weeks.deload_factor` (`0 < factor <= 1.50`), rounding to club plate increments (`2.5 kg` / `5.0 lb`) with a one-increment positive floor and explicit `effectiveLoadUnit`.

## Rules
- Every JSONB contract (including `scaling_variants` and `scaling_overrides`) MUST carry `schema_v` and decode via strict allow-listed Dart `sealed` codecs in `altis_core`.
- Keep all engine types pure Dart so both apps, unit tests, and future CLI tools share identical validation semantics.
- Never duplicate a workout template merely to support `rx` vs. `foundations` athletes—express differences through `scaling_variants`.

## Where
- Canonical domain entities & JSON validation: `packages/altis_core/lib/src/domain/entities.dart`
- Sealed polymorphic contracts, `ScalingResolver` & load math: `packages/altis_core/lib/src/engine/`
- Verification tests: `packages/altis_core/test/polymorphic_engine_test.dart`
- Authoritative SQL DDL & `CHECK` constraints: `supabase/migrations/20261226000001_initial_schema.sql`
