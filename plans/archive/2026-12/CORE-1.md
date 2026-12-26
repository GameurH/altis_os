---
title: Implement pure-Dart polymorphic block, prescription & metric union engine in altis_core
area: CORE
status: done
rank: 130
needs: []
milestone: M01
---

## Problem
Both `altis_coach` and `altis_athlete` must parse, validate, scale, and compute target loads across all 5 program categories identically without pulling Flutter or database dependencies into core business logic.

## Change
1. Implemented canonical domain enums (`ClubRole`, `ProgramCategory`, `BlockType`, `PrescriptionType`, `SessionStatus`, `ScalingTier`), strict `JsonValidation`, `Result<T>`, and canonical workout/session/benchmark entities (`WorkoutTemplate`, `WorkoutBlock`, `BlockItem`, `AthleteBenchmark`, `WorkoutSession`, `SetLog`) with Postgres `toRowJson()` parity in `packages/altis_core/lib/src/domain/`.
2. Implemented exhaustive sealed `Prescription`, `MetricResult`, and `BlockTimerConfig` unions with strict `schema_v: 1` allow-listed codecs, `ScalingResolver` (`rx`, `performance`, `foundations` tier patches & cross-type switches, `effectiveLoadUnit`, resolved non-medical boundary propagation), `LoadCalculator` (non-zero plate rounding floor, `deload_factor <= 1.50`), and RFC 9562 `UuidV7`.
3. Achieved 97.4% line coverage across `packages/altis_core` and passed read-only `adversarial-review` with 0 CRITICAL/HIGH/MEDIUM findings.

## Done when
- `packages/altis_core` has zero `package:flutter`, `material_ui`, `supabase_flutter`, or `drift` imports.
- Unit tests verify round-trip serialization, `%1RM` plate rounding (`2.5 kg` / `5.0 lb`), deload factor scaling, tier override resolution, Postgres row parity, and UUIDv7 ordering at >=90% coverage.

## Verify
```bash
bash scripts/check_boundaries.sh
dart test packages/altis_core/test/
melos run check
melos run check_docs
```
