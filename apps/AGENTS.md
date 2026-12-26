# `apps/` — Folder-Scoped Agent Rules

1. **Thin Composition Roots:** `apps/altis_athlete` and `apps/altis_coach` wire `GetIt` dependency injection, `go_router` routes, and theme/l10n shells. Keep domain logic in `packages/altis_core` and reusable feature code in `packages/modules/altis_*`.
2. **Environment Secrets Only:** Load `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` strictly via `SupabaseEnvConfig.fromEnvironment()` (`--dart-define` / `--dart-define-from-file=.env`). Never hardcode project URLs or keys.
3. **Design System Compliance:** Consume `AltisTheme`, `AltisTokens`, and `altis_ui` components—never inline raw hex colors or bypass `NonMedicalBoundaryBanner` on mobility/recovery routes.
4. **Offline Critical Path (`altis_athlete`):** Never await remote Supabase calls inside active set-logging or timer callbacks.
