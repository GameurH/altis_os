---
title: ADR-003 Database-Enforced Multi-Tenant Isolation via Supabase RLS
type: adr
status: active
updated: 2026-12-26
code_refs:
  - supabase/config.toml
  - supabase/migrations/20261226000002_rls_and_storage.sql
  - supabase/tests/rls_tenancy_test.sql
related:
  - docs/architecture/Tenancy and RLS Model.md
  - docs/adrs/002-offline-first-supabase-sync.md
---

## Why
ALTIS stores multi-club rosters, proprietary coaching programs, and sensitive athlete readiness/training logs in a shared Postgres cluster. Relying on Flutter client query filters creates catastrophic cross-club IDOR/BOLA risks. Baking `club_id` + RLS into the initial schema ensures operator-provisioned pilot clubs graduate seamlessly to multi-club SaaS without a data migration.

## What
Every tenant-scoped table carries a denormalized, indexed `club_id` and enforces Row-Level Security across four club roles (`club_owner`, `head_coach`, `group_coach`, `athlete`):
- **Non-Exposed `private` Helpers:** Membership checks (`private.club_role`, `private.is_club_admin_or_head_coach`, `private.is_group_coach`, `private.is_group_member`, `private.can_read_athlete_in_club`) live in the `private` schema excluded from PostgREST `api.schemas`, run `SECURITY DEFINER` with `SET search_path = ''`, and derive caller identity exclusively from `(select auth.uid())`.
- **InitPlan-Optimized Policies:** All policies target `TO authenticated` and wrap helper/auth calls in scalar subqueries `(select ...)` so Postgres caches the evaluation once per statement instead of per row.
- **Views & Storage:** All analytics views declare `WITH (security_invoker = true)`. Private bucket `club-media` scopes paths to `<club_id>/...` with explicit `SELECT`, `INSERT`, `UPDATE`, and `DELETE` policies.

## Rules
- Enable RLS on 100% of tables in `public`; never grant table access to `anon`.
- Never use deprecated `auth.role()` or user-editable `user_metadata` claims in authorization logic.
- Every `UPDATE` policy MUST define both `USING` and `WITH CHECK` alongside a matching `SELECT` policy to prevent silent 0-row updates or `club_id`/`athlete_id` hijacking.
- Every schema or policy change MUST add/update pgTAP assertions in `supabase/tests/rls_tenancy_test.sql` and pass `supabase db advisors`.

## Where
- PostgREST schema exposure config: `supabase/config.toml`
- RLS policies, `private` helpers & Storage rules: `supabase/migrations/20261226000002_rls_and_storage.sql`
- Automated pgTAP RLS verification: `supabase/tests/rls_tenancy_test.sql`
