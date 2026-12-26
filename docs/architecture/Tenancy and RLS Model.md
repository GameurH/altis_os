---
title: Tenancy and RLS Model
type: guide
status: active
updated: 2026-12-26
code_refs:
  - supabase/config.toml
  - supabase/migrations/20261226000002_rls_and_storage.sql
  - supabase/tests/rls_tenancy_test.sql
related:
  - docs/adrs/003-rls-multi-tenant-isolation.md
  - docs/Glossary.md
---

## Why
Every club's rosters, proprietary programming, and athlete readiness/training logs share a single Supabase Postgres instance. Enforcing tenant isolation and role permissions strictly at the database layer eliminates application-layer IDOR vulnerabilities and keeps multi-club scale safe from day one.

## What
ALTIS isolates data by `club_id` across four roles (`club_owner`, `head_coach`, `group_coach`, `athlete`):
- **Club Owner:** Full control of club settings, memberships, groups, programs, media, and read access to all club athlete logs.
- **Head Coach:** Manages groups, exercises, programs, assignments, and invites; reads all athlete logs within the club.
- **Group Coach:** Manages rosters and edits drafts for assigned groups; reads workout logs exclusively for athletes belonging to their assigned groups.
- **Athlete:** Reads club metadata, assigned groups, and `published` programs assigned to their groups; owns full write access strictly to their own `workout_sessions`, `set_logs`, and `athlete_benchmarks`.

Membership checks run through non-exposed `private.*` `SECURITY DEFINER` helpers (`SET search_path = ''`, caller derived strictly from `(select auth.uid())`) invoked inside scalar subqueries `(select private.club_role(club_id))` so Postgres caches evaluations via InitPlan.

## Rules
- Every table in `public` MUST enable RLS and specify explicit `TO authenticated` policies.
- Never trust `user_metadata` claims or deprecated `auth.role()` in SQL policies or Edge Functions.
- Every `UPDATE` policy MUST include both `USING` and `WITH CHECK` and pair with a matching `SELECT` policy.
- Storage uploads into `club-media` MUST use `<club_id>/...` folder prefixes and grant `SELECT` + `INSERT` + `UPDATE` for coach upserts.

## Where
- PostgREST exposure config: `supabase/config.toml`
- RLS policies, `private` helpers & `group_adherence_7d` view: `supabase/migrations/20261226000002_rls_and_storage.sql`
- pgTAP multi-club isolation suite: `supabase/tests/rls_tenancy_test.sql`
