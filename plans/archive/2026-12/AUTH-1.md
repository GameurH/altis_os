---
title: Build altis_auth session/role context & operator-provisioned club invite Edge Functions
area: AUTH
status: done
rank: 150
needs:
  - OPS-1
  - DATA-2
milestone: M01
---

## Problem
Clients must authenticate safely against Supabase without hardcoded keys, resolve the active club and role context from `club_memberships`, and onboard coaches and athletes into operator-provisioned clubs via expiring single-use invite tokens.

## Change
1. Enforce `--dart-define` environment loading and `service_role` rejection in `SupabaseEnvConfig` (`packages/modules/altis_auth`).
2. Complete Deno Edge Functions `supabase/functions/invite-member/index.ts` and `supabase/functions/accept-invite/index.ts` using server-side `Deno.env` secrets and hashed tokens.
3. Wire Supabase Auth session hydration and active `ClubSessionContext` resolution into `altis_athlete` and `altis_coach` via `GetIt`.

## Done when
- Client bootstrap throws immediately if `SUPABASE_URL`/`SUPABASE_PUBLISHABLE_KEY` are missing or if a secret key is supplied.
- Coach can generate an expiring invite token and an athlete can redeem it once to join the assigned club and training group.
- Expired or replayed invite tokens return HTTP 410/409 without mutating memberships.

## Verify
```bash
dart test packages/modules/altis_auth/test/
melos run check
```
