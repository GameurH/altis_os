---
title: Local Supabase Development Guide
type: guide
status: active
updated: 2026-12-26
code_refs:
  - supabase/config.toml
  - supabase/migrations/
  - supabase/tests/rls_tenancy_test.sql
  - supabase/seed.sql
  - .env.example
related:
  - docs/architecture/Tenancy and RLS Model.md
  - docs/guides/Running Verification Gates.md
---

## Why
Testing migrations, Row-Level Security policies, pgTAP isolation assertions, and Edge Functions locally prevents regressions from ever reaching staging or production clubs.

## What
Standard local Supabase workflow using the Supabase CLI and Docker:
1. Copy `.env.example` to `.env` and populate local `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` from `supabase status`.
2. Start the local stack (`supabase start`) and rebuild schema + hybrid club seed (`supabase db reset --local`).
3. Run the pgTAP multi-tenant RLS isolation suite (`supabase test db`) and security/performance lint (`supabase db advisors --local`).
4. Launch Flutter apps with `--dart-define-from-file=.env` so zero credentials ever appear in source code.

## Rules
- Never run `supabase db reset --linked` against shared remote environments.
- Create new migrations via `supabase migration new <descriptive_name>` and never edit an already-merged migration file.
- Every new table or RLS change MUST include positive and negative pgTAP assertions in `supabase/tests/`.

## Where
- Local Supabase configuration & seed: `supabase/config.toml`, `supabase/seed.sql`
- SQL migrations & pgTAP tests: `supabase/migrations/`, `supabase/tests/`
- Client environment template: `.env.example`
