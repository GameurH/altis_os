---
title: Implement Supabase RLS policies, private RBAC helpers & pgTAP isolation suite
area: DATA
status: done
rank: 140
needs:
  - DATA-1
milestone: M01
---

## Problem
`DATA-1` creates all ALTIS tables in `public`, which are exposed to the Supabase Data API. Without database-enforced Row-Level Security, any authenticated user could read or mutate another club's groups, programs, or athlete workout logs.

## Change
1. Authored `supabase/migrations/20261226000002_rls_and_storage.sql` and forward-only `supabase/migrations/20261226000004_rls_and_tenancy_hardening.sql` with non-exposed `private` `SECURITY DEFINER` helpers (`SET search_path = ''`, caller derived strictly from `(select auth.uid())`, requiring `club_memberships.status = 'active'`).
2. Replaced every `FOR ALL` policy with explicit `INSERT`/`UPDATE`/`DELETE` policies (`TO authenticated`, both `USING` and `WITH CHECK` on `UPDATE`), scoping athletes to assigned `published` program hierarchies and `group_coach` to athlete roster rows + draft/assigned-group programs.
3. Hardened `club-media` Storage policies with `private.storage_club_role(name)` safe UUID parsing and enforced `WITH (security_invoker = true)` on `group_adherence_7d`.
4. Expanded `supabase/tests/rls_tenancy_test.sql` to 44 pgTAP assertions covering structural advisors invariants, composite FKs, exercise scope & reassignment triggers, full 2-club × 4-role + suspended + demoted-coach matrix, Storage UUID/traversal helper, and hardened `sync_push_batch`.

## Done when
- Every table in `public` has RLS enabled and zero policies reference deprecated `auth.role()` or `user_metadata`.
- `supabase test db` passes all 44 pgTAP assertions.
- Strict `supabase db advisors --local` CI gate reports 0 `ERROR`/`WARN` findings.

## Verify
```bash
supabase db reset --local
supabase test db
supabase db advisors
melos run check_docs
```
