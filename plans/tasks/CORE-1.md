---
title: Implement pure-Dart polymorphic block, prescription & metric union engine in altis_core
area: CORE
status: now
rank: 130
needs: []
milestone: M01
---

## Problem
Both `altis_coach` and `altis_athlete` must parse, validate, scale, and compute target loads across all 5 program categories identically without pulling Flutter or database dependencies into core business logic.

## Change
1. Implement canonical domain enums (`ClubRole`, `ProgramCategory`, `BlockType`, `PrescriptionType`, `SessionStatus`, `ScalingTier`) and `Result<T>` in `packages/altis_core/lib/src/domain/`.
2. Implement exhaustive sealed `Prescription`, `MetricResult`, and `BlockTimerConfig` unions with `schema_v` codecs, `scaling_variants` tier merge helper, `LoadCalculator`, and RFC 9562 `UuidV7` generator.
3. Achieve >=90% unit test coverage across all 5 program categories and invalid-payload rejection paths.

## Done when
- `packages/altis_core` has zero `package:flutter`, `supabase_flutter`, or `drift` imports.
- Unit tests verify round-trip serialization, `%1RM` plate rounding (`2.5 kg` / `5.0 lb`), deload factor scaling, tier override resolution, and UUIDv7 ordering.

## Verify
```bash
bash scripts/check_boundaries.sh
dart test packages/altis_core/test/
```
