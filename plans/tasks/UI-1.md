---
title: Establish altis_ui design tokens, gym-floor themes & accessible metric primitives
area: UI
status: next
rank: 170
needs:
  - OPS-1
milestone: M01
---

## Problem
Both apps need a shared visual foundation optimized for sweaty-hand gym-floor ergonomics and dense Coach Studio views without ad-hoc hex colors or hardcoded UI copy.

## Change
1. Finalize Layer 1 `AltisTokens` (high-contrast gym dark & studio light palettes, tabular numerals, spacing/radius scales) and `AltisTheme` in `packages/altis_ui`.
2. Build Layer 2 primitives (`AltisMetricStepper`, tier pill badges, high-contrast action buttons) enforcing >=48dp tap targets and WCAG AA contrast.
3. Build Layer 3 `NonMedicalBoundaryBanner` and wire `packages/altis_ui/lib/l10n/app_en.arb` localization generation.

## Done when
- `packages/altis_ui` depends solely on `flutter` and `altis_core`.
- Widget tests assert >=48dp tap target bounds on all gym-floor controls and verify `NonMedicalBoundaryBanner` rendering.

## Verify
```bash
bash scripts/check_boundaries.sh
flutter test packages/altis_ui/test/
```
