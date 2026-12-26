# ALTIS (`altis_os`) — Agent Operating Contract

## Mission & Architecture
ALTIS is a Flutter (Melos 8 Dart pub workspace) + Supabase multi-group athletic club workout platform (`Club → Training Groups → Multi-Category Programs`). Read `plans/HANDOFF.md` on session start, then inspect `docs/Context Brief.md` and `docs/Glossary.md` before changing domain or schema code.

## M01 Locked Product Defaults
- **Pilot Club Discipline:** Multi-Discipline Strength & Conditioning / Hybrid Athletic Club (`rx`, `performance`, `foundations`).
- **Tenancy Posture:** Multi-club `club_id` + RLS schema from Day 1 with operator-provisioned single-club onboarding UX in `M01`.

## Repo Layout & Hard Boundaries
- `apps/altis_athlete/` — iOS/Android gym-floor companion (`GetIt` + `go_router`).
- `apps/altis_coach/` — Web/Desktop/Tablet Coach Studio (`GetIt` + `go_router`).
- `packages/altis_core/` — **PURE DART ONLY.** Never import `package:flutter`, `supabase_flutter`, or `drift`.
- `packages/altis_ui/` — Shared Flutter design system. Never import Supabase, Drift, or `packages/modules/*`.
- `packages/modules/altis_*` — Cohesive feature & infrastructure modules (`altis_auth`, `altis_club`, `altis_programs`, `altis_session`, `altis_sync`, `altis_media`, `altis_analytics`).
- `supabase/` — Postgres migrations, Deno Edge Functions, pgTAP RLS tests, and `seed.sql`.
- `docs/` — Architecture, ADRs, PRDs, and guides (**how & why ONLY — zero checklists, statuses, or dates**).
- `plans/` — Roadmaps, milestones, task cards, Obsidian bases, and `HANDOFF.md` (**all work state lives here**).

## Non-Negotiable Rules
1. **Polymorphic engine first:** Never add category-specific workout tables (`strength_workouts`, `hiit_workouts`). Extend `workout_blocks` / `block_items` typed schemas + Dart sealed classes in `altis_core` with `schema_v`.
2. **Offline gym-floor invariant:** Active workout execution and set logging MUST write locally to Drift/SQLite + `sync_outbox` first and never await network I/O on the UI critical path.
3. **Supabase security:** Enable RLS on every `public` table; use `TO authenticated` and `(select auth.uid())`; never use deprecated `auth.role()` or `user_metadata` for authz; include `USING` + `WITH CHECK` on `UPDATE` policies; use `security_invoker = true` on views; keep `SECURITY DEFINER` helpers in non-exposed `private` schema with `SET search_path = ''`.
4. **Secrets hygiene:** Never hardcode Supabase URLs, publishable keys, or `service_role` keys. Clients load exclusively via `--dart-define` / `.env`; `service_role` is restricted to server-side Edge Functions.
5. **Non-medical boundary:** Mobility/recovery UI and copy must never offer medical diagnosis, injury clearance, or clinical physical therapy prescriptions.
6. **Plan & doc discipline:** Max 2 `now` milestones and max 3 `now` tasks in `plans/`. Cap docs at ~300 lines with `Why / What / Rules / Where`. Mark replaced ADRs `status: superseded` instead of rewriting history. Update `plans/HANDOFF.md` (<8 KB) before ending any multi-step session.

## Standard Work Loop & Single Verification Gate
1. Pick one `now` task card in `plans/tasks/` (verify `needs` are satisfied).
2. Read the task's `Problem / Change / Done when / Verify` and load relevant `.agents/skills/<name>/SKILL.md`.
3. Implement minimal, scoped changes (code + migrations + tests + `docs/` `code_refs` updates).
4. Run the single verification gate before claiming completion:
   - **Code & DB Gate:** `melos run check`
   - **Docs & Plan Gate:** `melos run check_docs`
5. Run read-only `adversarial-review` on any PR touching RLS, sync outbox, auth, or polymorphic schema contracts.
