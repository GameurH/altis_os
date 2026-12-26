---
name: program-engine
description: Extend the ALTIS polymorphic workout engine (block types, prescriptions, timers, scaling variants, and %1RM calculations) across altis_core and Postgres constraints.
---

# `program-engine` Skill

## When to Use
Invoke when adding or modifying `BlockType`, `Prescription`, `MetricResult`, `BlockTimerConfig`, `scaling_variants`, or `LoadCalculator` logic.

## Procedure
1. **No Per-Category Tables:** Express every new training modality through composable blocks and typed JSONB payloads—never propose per-category tables.
2. **Versioned Contract (`schema_v`):** Add or extend a `sealed` subtype in `packages/altis_core/lib/src/engine/` with exhaustive `switch` decoding and strict `schema_v` validation.
3. **Sync SQL & Glossary:** Update matching `CHECK` constraints in a new Supabase migration (`supabase-schema`) and keep wire identifiers aligned in `docs/Glossary.md`.
4. **Scaling & Non-Medical Checks:** Verify `scaling_variants` merge cleanly for `rx`, `performance`, and `foundations`, and preserve `requiresNonMedicalBoundary` on `mobility_recovery`.
5. **Test & Verify:** Add round-trip and negative serialization tests in `packages/altis_core/test/`, run `bash scripts/check_boundaries.sh`, and run `melos run check`.
