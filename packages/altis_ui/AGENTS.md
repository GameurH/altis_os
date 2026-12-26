# `packages/altis_ui/` — Folder-Scoped Agent Rules

1. **Dependency Ceiling (Mechanically Enforced):** Depend ONLY on `flutter` and `altis_core`. Never import `supabase_flutter`, `drift`, or any `packages/modules/*` package.
2. **3-Layer Hierarchy:** Keep tokens/themes in `src/tokens/` & `src/theme/`, accessible primitives in `src/primitives/`, and domain patterns in `src/components/`.
3. **Gym-Floor Ergonomics:** All interactive controls MUST be >=48×48dp (`AltisTokens.minTapTarget`), use tabular numerals for timers/loads/reps, and maintain WCAG AA contrast in both dark and light themes.
4. **Localization:** Add user-facing copy to `lib/l10n/app_en.arb` using the `add-l10n` skill.
