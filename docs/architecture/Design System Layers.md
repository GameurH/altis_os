---
title: Design System Layers
type: guide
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
  - docs/adrs/005-altis-ui-design-system-layers.md
  - docs/prds/Athlete Gym-Floor Runner.md
---

## Why
Gym floors present harsh overhead glare, low-light corners, chalky hands, and tight rest clocks; Coach Studio requires high information density across tablets and desktops. A disciplined 3-layer design system keeps both apps fast, consistent, and accessible without leaking presentation concerns into `altis_core`.

## What
`packages/altis_ui` enforces three strict visual layers:
1. **Tokens (`src/tokens/`, `src/theme/`):** `AltisTokens` color palettes (high-contrast gym dark, daylight studio light, Scaling Tier & Program Category accents), breakpoints (`breakpointCompact`, `breakpointExpanded`), spacing constants (`spaceXs`–`spaceXl`), radii, ergonomic bounds (`minTapTarget = 48.0`, `gymActionHeight = 56.0`), and `FontFeature.tabularFigures()` numeric typography.
2. **Primitives (`src/primitives/`):** Low-level controls (`AltisActionButton`, `AltisMetricStepper`, `AltisTierPill`, `AltisCategoryBadge`, `AltisBlockTypeChip`, `AltisInlineBanner`) enforcing ≥48dp hit targets and accessibility labels.
3. **Domain Components (`src/components/`):** Composed ALTIS patterns (`NonMedicalBoundaryBanner`, `AltisAdaptiveShell`, timer faces, set rows) backed by `packages/altis_ui/lib/l10n/` ARB strings.

## Rules
- Never inline raw `Color(0x...)` hex codes or unstandardized spacing literals inside `apps/*` or `packages/modules/*`.
- Never depend on Supabase, Drift, or feature modules inside `packages/altis_ui`.
- Every Mobility/Recovery screen MUST render `NonMedicalBoundaryBanner` prominently before exercise execution.

## Where
- Design tokens & themes: `packages/altis_ui/lib/src/tokens/`, `packages/altis_ui/lib/src/theme/`
- Primitives & components: `packages/altis_ui/lib/src/primitives/`, `packages/altis_ui/lib/src/components/`
- L10n ARB source: `packages/altis_ui/lib/l10n/app_en.arb`
