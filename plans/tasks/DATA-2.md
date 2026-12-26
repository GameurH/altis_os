---
title: Implement Supabase RLS policies, private RBAC helpers & pgTAP isolation suite
area: DATA
status: next
rank: 140
needs:
  - DATA-1
milestone: M01
---

## Problem
`DATA-1` creates all ALTIS tables in `public`, which are exposed to the Supabase Data API. Without database-enforced Row-Level Security, any authenticated user could read or mutate another club's groups, programs, or athlete workout logs.

## Change
1. Create a non-exposed `private` schema with `SECURITY DEFINER` (`SET search_path = ''`) helpers `private.club_role`, `private.is_club_admin_or_head_coach`, `private.is_group_coach`, `private.is_group_member`, and `private.can_read_athlete_in_club` deriving identity strictly from `(select auth.uid())`.
2. Enable RLS on all 15 `public` tables with explicit `TO authenticated` policies covering all 4 roles, enforcing both `USING` and `WITH CHECK` on every `UPDATE` policy plus matching `SELECT` policies.
3. Add `public.group_adherence_7d` view with `security_invoker = true` and `club-media` Storage bucket policies (`SELECT`/`INSERT`/`UPDATE`/`DELETE`).
4. Verify multi-club isolation and `club_id` reassignment denial via `supabase/tests/rls_tenancy_test.sql` (pgTAP).

## Done when
- Every table in `public` has RLS enabled and zero policies reference deprecated `auth.role()` or `user_metadata`.
- `supabase test db` passes 100% of positive and negative isolation assertions across 2 clubs and 4 roles.
- `supabase db advisors --local` reports 0 security or RLS performance warnings.

## Verify
```bash
supabase db reset --local
supabase test db
supabase db advisors --local
melos run check_docs
```
