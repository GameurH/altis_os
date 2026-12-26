---
title: Tenancy and RLS Model
type: guide
status: active
updated: 2026-12-26
code_refs:
  - supabase/config.toml
  - supabase/migrations/20261226000002_rls_and_storage.sql
  - supabase/migrations/20261226000004_rls_and_tenancy_hardening.sql
  - supabase/functions/_shared/invite_helpers.ts
  - supabase/functions/invite-member/index.ts
  - supabase/functions/accept-invite/index.ts
  - supabase/tests/rls_tenancy_test.sql
  - packages/modules/altis_auth/lib/altis_auth.dart
related:
  - docs/adrs/003-rls-multi-tenant-isolation.md
  - docs/Glossary.md
---

## Why
Every club's rosters, proprietary programming, and athlete readiness/training logs share a single Supabase Postgres instance. Enforcing tenant isolation, composite foreign keys, and role permissions strictly at the database layer eliminates application-layer IDOR vulnerabilities and keeps multi-club scale safe from day one.

## What
ALTIS isolates data by `club_id` across four roles (`club_owner`, `head_coach`, `group_coach`, `athlete`):
- **Club Owner:** Full control of club settings, memberships, groups, programs, media, and read access to all club athlete logs.
- **Head Coach:** Manages groups, exercises, programs, assignments, and invites; reads all athlete logs within the club.
- **Group Coach:** Manages **athlete** roster rows (`group_role = 'athlete'`) inside assigned groups (never escalating to `coach`); edits child rows (`program_weeks` → `block_items`) of `draft` programs or programs assigned to their coached group(s) while `programs` header CRUD remains `club_owner`/`head_coach`; reads workout logs exclusively for athletes belonging to their assigned groups.
- **Athlete:** Reads club metadata, assigned groups, and `published` program hierarchies (`programs` → `program_weeks` → `workout_templates` → `workout_blocks` → `block_items`) assigned to their groups; owns write access strictly to their own `workout_sessions`, `set_logs` (soft-deleted via `UPDATE` of `deleted_at`), and `athlete_benchmarks`.

Relational integrity and authorization layers:
- **Composite Tenant Foreign Keys:** Child tables enforce `(club_id, <parent_id>)` foreign keys against parent `unique (club_id, id)` constraints (using Postgres 15 `on delete set null (<col>)` for nullable references so `club_id` is never cleared) and `private.enforce_exercise_club_scope()` rejects referencing another club's private exercises.
- **Non-Exposed `private` Helpers:** Membership, program hierarchy, and Storage path checks (`private.storage_club_role`) run `SECURITY DEFINER` with `SET search_path = ''`, require `club_memberships.status = 'active'`, derive caller strictly from `(select auth.uid())`, and are wrapped in scalar subqueries `(select ...)` for InitPlan caching.
- **Single Permissive Policy per Action:** Write policies use explicit `FOR INSERT`, `FOR UPDATE`, and `FOR DELETE` (never `FOR ALL` overlapping `FOR SELECT`) so `supabase db advisors` reports zero `multiple_permissive_policies` warnings.

## Rules
- Every table in `public` MUST enable RLS and specify explicit `TO authenticated` policies.
- Never trust `user_metadata` claims or deprecated `auth.role()` in SQL policies or Edge Functions.
- Every `UPDATE` policy MUST include both `USING` and `WITH CHECK` and pair with a matching `SELECT` policy.
- Storage uploads into `club-media` MUST use `<club_id>/...` folder prefixes parsed safely via `private.storage_club_role(name)` and grant `SELECT` + `INSERT` + `UPDATE` for coach upserts.

## Where
- PostgREST exposure config: `supabase/config.toml`
- Base RLS policies & `group_adherence_7d` view: `supabase/migrations/20261226000002_rls_and_storage.sql`
- Forward-only composite FK, index, RBAC & explicit DML hardening: `supabase/migrations/20261226000004_rls_and_tenancy_hardening.sql`
- pgTAP multi-club isolation & role matrix suite: `supabase/tests/rls_tenancy_test.sql`
