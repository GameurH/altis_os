---
name: add-l10n
description: Add or update localized ALTIS strings in ARB catalogs without hardcoded UI text or gym-floor layout truncation.
---

# `add-l10n` Skill

## When to Use
Invoke whenever adding user-facing labels, button captions, timer status copy, error messages, or non-medical disclaimers.

## Procedure
1. **Vocabulary Alignment:** Confirm domain nouns match `docs/Glossary.md` (`Club`, `Training Group`, `Scaling Tier`, `Workout Block`, `Set Log`).
2. **Author ARB Keys:** Add descriptive camelCase keys with `@key` placeholder metadata to `packages/altis_ui/lib/l10n/app_en.arb` (and matching locale ARB files as added).
3. **ICU Plurals & Units:** Use ICU plural/select syntax for set/round counts and offline queue counters; keep metric/imperial units (`kg`/`lb`) parameterized.
4. **Compact Layout Audit:** Ensure gym-floor action labels remain concise so localized strings never overflow `AltisMetricStepper` or timer headers.
5. **Verify:** Regenerate localization bindings and run `melos run check`.
