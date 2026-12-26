---
name: feature-recipe
description: Implement an end-to-end vertical ALTIS feature across altis_core, packages/modules/altis_*, altis_ui, and apps/* without violating package boundaries.
---

# `feature-recipe` Skill

## When to Use
Invoke when building a vertical slice spanning domain logic, persistence/sync, DI/routing, and Flutter UI.

## Procedure
1. **Task Grounding:** Read the active `now` task card in `plans/tasks/` and its referenced ADRs.
2. **Core First (`packages/altis_core`):** Add pure-Dart models, enums, and domain validation rules with unit tests. Never import Flutter, Drift, or Supabase here.
3. **Module Layer (`packages/modules/altis_*`):** Implement repository/service logic. For athlete gym-floor mutations, write to `OutboxStore` first—never await remote network calls on the tap path.
4. **Design System (`packages/altis_ui`):** Add any reusable primitives/components using `AltisTokens` and ARB strings via `add-l10n`.
5. **App Wiring (`apps/altis_athlete` or `apps/altis_coach`):** Register services in `lib/app/di.dart` (`GetIt`) and wire routes via `go_router`.
6. **Docs & Gate:** Update `code_refs` in affected `docs/` files, run `melos run check` and `melos run check_docs`, and invoke `adversarial-review` if touching auth, RLS, sync, or engine schemas.
