---
title: Build altis_coach Club Roster, Exercise Library & Polymorphic Weekly Block Builder UI
area: COACH
status: done
rank: 250
needs:
  - COACH-1
  - COACH-2
  - UI-2
milestone: M02
---

## Problem
Coaches need fast Web/Desktop/Tablet screens inside `altis_coach` to manage Training Groups and athlete Scaling Tiers, curate club Exercises, and author 7-day mixed-modality workouts across all 5 program categories without falling back to spreadsheets.

## Change
1. Wire `go_router` routes in `apps/altis_coach` for `/roster`, `/exercises`, `/programs`, and `/programs/:programId/weeks/:weekId` inside `AltisAdaptiveShell`.
2. Build Club/Group Roster screen with Training Group create/archive, inline athlete `ScalingTier` switcher, and invite creation dialog gated by `ClubPermissionPolicy`.
3. Build searchable Exercise Library showing read-only global seed badges alongside club-owned create/edit/delete forms.
4. Build unified 7-day Polymorphic Block Builder with quick presets, typed prescription editors, inline `scaling_variants`, live `ScalingResolver` tier preview, Group Coach scope gating, and mandatory `NonMedicalBoundaryBanner` on Mobility/Recovery tracks.

## Done when
- All Coach Studio routes navigate cleanly and honor role-based permissions in the UI.
- Mobility/Recovery tracks display `NonMedicalBoundaryBanner` automatically.
- Widget tests cover roster tier switching, read-only global exercises, and mixed-category block building.

## Verify
```bash
(cd apps/altis_coach && flutter test)
melos run check
melos run check_docs
```
