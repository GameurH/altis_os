---
title: Wire altis_coach Group Publishing flow & verify M02 Publish-to-Drift E2E gate
area: COACH
status: done
rank: 260
needs:
  - DATA-3
  - COACH-3
milestone: M02
---

## Problem
To close `M02`, Coach Studio must connect the weekly authoring UI to the live `publish-program-week` Edge Function with optimistic conflict recovery and prove end-to-end in CI that a published multi-category week syncs cleanly into Drift within 3 seconds.

## Change
1. Wire `publish-program-week` invocation into `altis_coach` with a multi-group assignment picker, non-medical boundary confirmation, publish summary, and explicit `409 Conflict` refresh/retry recovery UI.
2. Add `scripts/smoke_coach_publish.sh` and wire it into CI `supabase_db` to verify publishing a 5-day multi-category week for 2 groups, rejecting a stale-version concurrent publish with `409`, and pulling the hydrated payload into Drift in `<3s` with 0 cross-club reads.
3. Archive `M02` and promote `M03` once all gate criteria pass.

## Done when
- Publishing flow handles success, validation (`422`), permission (`403`), and optimistic version conflict (`409`) cleanly in `altis_coach`.
- CI `supabase_db` passes `scripts/smoke_coach_publish.sh` alongside pgTAP, advisors, and `smoke_offline_sync.sh`.
- `M02` exit gate is satisfied and recorded in `plans/HANDOFF.md`.

## Verify
```bash
bash scripts/smoke_coach_publish.sh
melos run check
melos run check_docs
```
