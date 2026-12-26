---
name: flutter-ui-design
description: Design and build ALTIS Flutter UI across altis_ui, altis_athlete, and altis_coach following 3-layer design tokens and gym-floor ergonomics.
---

# `flutter-ui-design` Skill

## When to Use
Invoke when creating or modifying Flutter widgets, themes, layouts, timers, or Coach Studio authoring views.

## Procedure
1. **3-Layer Strictness (`packages/altis_ui`):**
   - Put colors, spacing, radii, and tabular typography in `src/tokens/` & `src/theme/`.
   - Put reusable inputs/controls in `src/primitives/`.
   - Put domain patterns (`NonMedicalBoundaryBanner`, timers, set rows) in `src/components/`.
   - Never import Supabase, Drift, or `packages/modules/*` into `altis_ui`.
2. **Zero Inline Magic Values:** Never write raw hex `Color(0x...)` literals or ad-hoc padding inside `apps/*` or `packages/modules/*`; reference `AltisTokens` and `Theme.of(context)`.
3. **Gym-Floor Ergonomics (`altis_athlete`):**
   - Minimum `48×48dp` tap targets (`AltisTokens.minTapTarget`), `56dp` primary gym actions.
   - Mandatory `FontFeature.tabularFigures()` on live timers, loads, reps, and paces.
   - <=2 taps for common working-set completion; WCAG AA contrast in dark gym theme.
4. **Non-Medical Safety:** Display `NonMedicalBoundaryBanner` on every Mobility/Recovery flow.
5. **Verify:** Add widget tests asserting tap target size and behavior, then run `melos run check`.
