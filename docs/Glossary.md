---
title: ALTIS Domain & Architecture Glossary
type: guide
status: active
updated: 2026-12-26
code_refs:
  - packages/altis_core/lib/src/domain/enums.dart
  - packages/altis_core/lib/src/domain/entities.dart
  - supabase/migrations/20261226000001_initial_schema.sql
related:
  - docs/Context Brief.md
  - docs/adrs/001-polymorphic-workout-engine.md
---

## Why
Coaching terminology, strength metrics, and multi-tenant data concepts overlap easily. A single canonical vocabulary keeps database tables, Dart symbols, UI labels, and coaching workflows aligned across apps and contributors.

## What
| Term | Canonical Definition | Code / Schema Identifier |
| :--- | :--- | :--- |
| **Club** | Top-level tenant representing an athletic organization owning groups, programs, media, and memberships. | `clubs` / `ClubRole` |
| **Training Group (Cohort)** | Roster of athletes training under shared program assignments and coaches (e.g., Competition Squad, Foundations Strength, Metabolic Engine). | `training_groups` / `TrainingGroupSummary` |
| **Scaling Tier** | Named difficulty/load track within a group (`rx`, `performance`, `foundations`) resolving block/item overrides without duplicating programs. | `assigned_tier` / `ScalingTier` |
| **Program Category** | High-level training modality: `strength_hypertrophy`, `conditioning_hiit`, `sport_skill`, `mobility_recovery`, or `periodized_hybrid`. | `programs.category` / `ProgramCategory` |
| **Mesocycle / Program Week** | Ordered training week inside a program carrying a `phase_label` and optional `deload_factor`. | `program_weeks` |
| **Workout Block** | Composable execution unit inside a workout template with a `block_type` and optional `timer_config`. | `workout_blocks` / `BlockType` |
| **Block Item** | Single prescribed exercise inside a block with a typed `prescription` payload and `scaling_variants`. | `block_items` / `Prescription` |
| **Workout Session** | Concrete athlete execution instance of a workout template carrying readiness check-ins and session RPE. | `workout_sessions` / `SessionStatus` |
| **Set Log** | Atomic logged execution unit (set, interval round, drill rep block, or mobility hold) carrying an `idempotency_key` and typed `metrics`. | `set_logs` / `MetricResult` |
| **Benchmark** | Verified athlete performance reference (1RM, 500m row pace, 10m sprint) used to auto-calculate relative prescriptions (`%1RM`). | `athlete_benchmarks` / `LoadCalculator` |
| **sRPE / Readiness** | Post-session Rating of Perceived Exertion (1–10) and pre-session Readiness/Soreness (1–5) used for non-medical load monitoring. | `session_rpe`, `readiness_score`, `soreness_score` |
| **Sync Outbox** | Local Drift table storing committed offline mutations awaiting idempotent batch delivery to Supabase. | `OutboxOperation` / `OutboxStore` |

## Rules
- Use exact identifiers from the table above in Postgres migrations, Dart classes, ARB localization keys, and documentation.
- Do not introduce synonyms (e.g., "Team" instead of Training Group, "Routine" instead of Workout Template, "Tenant" in user-facing UI instead of Club).
- Update this glossary in the same change whenever a new domain entity or enum value is introduced.

## Where
- Pure-Dart enums and entity definitions: `packages/altis_core/lib/src/domain/enums.dart`, `packages/altis_core/lib/src/domain/entities.dart`
- Authoritative SQL tables and `CHECK` constraints: `supabase/migrations/20261226000001_initial_schema.sql`
- Localization ARB terminology: `packages/altis_ui/lib/l10n/app_en.arb`
