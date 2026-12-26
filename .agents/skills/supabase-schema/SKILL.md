---
name: supabase-schema
description: Author or modify ALTIS Postgres migrations, RLS policies, private RBAC helpers, views, Storage policies, Edge Functions, and pgTAP isolation tests.
---

# `supabase-schema` Skill

## When to Use
Invoke for ANY change under `supabase/` (DDL, indexes, RLS policies, RPCs, views, Storage buckets, or Edge Functions).

## Procedure
1. **Create Migration:** Run `supabase migration new <descriptive_name>`. Never modify already-merged migrations.
2. **Postgres Best Practices:**
   - Use client-generated UUIDv7 PKs for offline entities, `text` instead of `varchar(n)`, `timestamptz` instead of `timestamp`, `numeric` for loads/paces.
   - Denormalize and index `club_id` on every tenant table; add explicit B-tree indexes on every FK and RLS column.
   - Enforce `CHECK (payload ? 'schema_v')` on every polymorphic JSONB column.
3. **Security & RLS Checklist:**
   - Enable RLS on 100% of `public` tables; target `TO authenticated` (never `auth.role()`).
   - Never read `user_metadata` in RLS or Edge Function authz.
   - Wrap `auth.uid()` and helper calls in `(select ...)` for InitPlan caching.
   - Define BOTH `USING` and `WITH CHECK` on every `UPDATE` policy (plus a matching `SELECT` policy).
   - Keep `SECURITY DEFINER` helpers in non-exposed `private` schema with `SET search_path = ''`, deriving caller strictly from `(select auth.uid())`.
   - Use `WITH (security_invoker = true)` on views and `SECURITY INVOKER` on `sync_push_batch`.
   - For Storage upserts, grant `SELECT`, `INSERT`, and `UPDATE` scoped to `<club_id>/`.
4. **Verify:** Add positive and negative isolation assertions to `supabase/tests/rls_tenancy_test.sql`, then run `supabase db reset --local && supabase test db && supabase db advisors --local`.
