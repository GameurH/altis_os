---
title: ADR-005 Layered altis_ui Design System
type: adr
status: active
updated: 2026-12-26
code_refs:
  - packages/altis_ui/lib/src/tokens/altis_tokens.dart
  - packages/altis_ui/lib/src/theme/altis_theme.dart
  - packages/altis_ui/lib/src/primitives/altis_action_button.dart
  - packages/altis_ui/lib/src/primitives/altis_block_type_chip.dart
  - packages/altis_ui/lib/src/primitives/altis_category_badge.dart
  - packages/altis_ui/lib/src/primitives/altis_inline_banner.dart
  - packages/altis_ui/lib/src/primitives/altis_metric_stepper.dart
  - packages/altis_ui/lib/src/primitives/altis_tier_pill.dart
  - packages/altis_ui/lib/src/components/altis_adaptive_shell.dart
  - packages/altis_ui/lib/src/components/non_medical_banner.dart
  - packages/altis_ui/l10n.yaml
  - packages/altis_ui/lib/l10n/app_en.arb
related:
  - docs/architecture/Design System Layers.md
  - docs/adrs/004-melos-monorepo-boundaries.md
---

## Why
Athletes log sets between heavy intervals with chalky or sweaty hands under harsh gym lighting, while coaches program multi-week blocks across dense desktop/tablet grids. Ad-hoc colors, jittery non-tabular timer numerals, and undersized buttons degrade both experiences and create visual drift across apps.

## What
All shared visual elements route exclusively through `packages/altis_ui`, organized in three strict layers:
1. **Layer 1 — Design Tokens (`src/tokens/`, `src/theme/`):** Semantic high-contrast dark gym-floor and studio light palettes (including Scaling Tier & Program Category accents), layout breakpoints, spacing/radius scales, tabular numeral styles (`FontFeature.tabularFigures()`), and ergonomic dimensions (`minTapTarget = 48.0`, `gymActionHeight = 56.0`).
2. **Layer 2 — Accessible Primitives (`src/primitives/`):** Reusable inputs and controls (`AltisActionButton`, `AltisMetricStepper`, `AltisTierPill`, `AltisCategoryBadge`, `AltisBlockTypeChip`, `AltisInlineBanner`) guaranteeing ≥48dp tap targets and semantic tooltips.
3. **Layer 3 — Domain Patterns (`src/components/`):** ALTIS-specific composites (`NonMedicalBoundaryBanner`, `AltisAdaptiveShell`, rest/EMOM timers, set rows, readiness check-in selectors).

## Rules
- Apps and feature modules MUST consume `AltisTokens` and `AltisTheme`—never inline raw hex `Color(...)` literals or magic spacing numbers.
- All timers, weights, reps, and paces MUST render with tabular figures to eliminate horizontal digit jitter.
- Every interactive gym-floor control MUST meet or exceed `AltisTokens.minTapTarget` (48×48dp) and WCAG AA contrast.
- All user-facing copy routes through `packages/altis_ui/lib/l10n/` ARB files.

## Where
- Tokens & themes: `packages/altis_ui/lib/src/tokens/`, `packages/altis_ui/lib/src/theme/`
- Primitives & domain components: `packages/altis_ui/lib/src/primitives/`, `packages/altis_ui/lib/src/components/`
- Localization ARB catalog: `packages/altis_ui/lib/l10n/app_en.arb`
- Ergonomic widget tests: `packages/altis_ui/test/altis_ui_test.dart`
