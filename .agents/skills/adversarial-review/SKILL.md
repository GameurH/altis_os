---
name: adversarial-review
description: Read-only security, tenancy, offline-resilience, and architecture audit for ALTIS diffs before merge. NEVER modifies files.
---

# `adversarial-review` Skill (READ-ONLY)

## Mode Constraint
**STRICTLY READ-ONLY.** Do NOT edit files, create commits, or auto-fix issues during this skill. Report concrete, severity-ranked findings (`CRITICAL`, `HIGH`, `MEDIUM`, `LOW`) with file paths and line numbers for the author to remediate.

## When to Use
Invoke before marking any PR or task `done` when changes touch Supabase migrations/RLS, Edge Functions, `altis_auth`, `altis_sync`, `altis_session`, or `altis_core` polymorphic contracts.

## Audit Checklist
1. **Multi-Tenant RLS & Authz:**
   - Any exposed table missing `ENABLE ROW LEVEL SECURITY`?
   - Any policy using deprecated `auth.role()`, `user_metadata`, missing `TO authenticated`, or missing `WITH CHECK` on `UPDATE`?
   - Any `SECURITY DEFINER` function in `public`, missing `SET search_path = ''`, or trusting a caller-supplied `user_id` parameter?
   - Any view missing `WITH (security_invoker = true)`?
2. **Secrets & Client Exposure:**
   - Any hardcoded Supabase URL, JWT, `sb_secret_`, or `service_role` key outside Edge Functions?
3. **Gym-Floor Offline Resilience:**
   - Any network `await` on active workout start, timer tick, or set logging?
   - Can retried outbox batches duplicate `set_logs` or regress `completed` sessions to `in_progress`?
4. **Monorepo & Polymorphic Integrity:**
   - Any Flutter/Supabase/Drift imports inside `packages/altis_core` or backend/module imports inside `packages/altis_ui`?
   - Any per-category table creep or polymorphic JSONB missing `schema_v`?
5. **Safety & Doc Hygiene:**
   - Any medical/diagnostic claims in Mobility/Recovery flows?
   - Any stale `docs/` `code_refs`, checklists in `docs/`, or `plans/` WIP cap violations?
