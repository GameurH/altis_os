# `supabase/` — Folder-Scoped Agent Rules

1. **Migrations Discipline:** Always author new changes via `supabase migration new <name>`. Never edit already-merged migrations or run `supabase db reset --linked`.
2. **Postgres Best Practices:** Prefer `text` over `varchar(n)`, `timestamptz` over `timestamp`, `numeric` for loads/paces, client UUIDv7 PKs for offline entities, and explicit B-tree indexes on every FK and RLS column.
3. **RLS Security Checklist:**
   - Enable RLS on every `public` table; specify explicit `TO authenticated` (never `auth.role()`).
   - Never trust `user_metadata` in authorization checks.
   - Wrap `auth.uid()` and helper calls in `(select ...)` for Postgres InitPlan caching.
   - Include BOTH `USING` and `WITH CHECK` on every `UPDATE` policy (plus a matching `SELECT` policy).
   - Keep `SECURITY DEFINER` helpers in non-exposed `private` schema with `SET search_path = ''`, deriving caller identity strictly from `(select auth.uid())`.
   - Declare `WITH (security_invoker = true)` on every view.
   - Keep `public.sync_push_batch` as `SECURITY INVOKER`.
4. **Mandatory Verification:** Update `supabase/tests/rls_tenancy_test.sql` and run `supabase db reset --local && supabase test db && supabase db advisors --local`.
