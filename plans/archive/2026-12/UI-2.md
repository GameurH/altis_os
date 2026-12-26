---
title: Add Coach Studio altis_ui components and ARB localization catalog
area: UI
status: done
rank: 240
needs:
  - COACH-1
milestone: M02
---

## Problem
Coach Studio needs reusable, token-driven layout and metadata primitives in `packages/altis_ui` plus localized ARB strings so `altis_coach` screens share accessible high-contrast visuals with zero hardcoded colors, spacing, or UI copy.

## Change
1. Add Layer 2/3 widgets in `packages/altis_ui`: `AltisCategoryBadge`, `AltisBlockTypeChip`, `AltisAdaptiveShell`, and `AltisInlineBanner` built strictly from `AltisTokens` and `Theme.of(context)`.
2. Add Coach Studio navigation, roster, exercise library, block builder, and publishing ARB keys to `packages/altis_ui/lib/l10n/app_en.arb` following `docs/Glossary.md` terminology and regenerate bindings with `melos run l10n`.
3. Add widget and WCAG AA contrast tests verifying adaptive shell breakpoints, tap target ergonomics, and non-overflowing localized labels.

## Done when
- Zero inline hex colors or hardcoded Coach Studio strings appear in the new components.
- `melos run l10n` regenerates clean typed `AltisLocalizations` bindings with no uncommitted drift.
- Widget and contrast tests pass in both light and dark themes.

## Verify
```bash
melos run l10n
(cd packages/altis_ui && flutter test)
melos run check
```
