---
title: Coach Studio Programming & Group Publishing
milestone: M02
horizon: H1
status: next
target: altis_coach Club/Group roster setup, Exercise Library, polymorphic Block Builder across all 5 categories, weekly calendar, and Group Publishing.
gate: Coach authors a 5-day multi-category week for 2 groups and publishes in <15 min; published payload syncs cleanly to Drift cache within 3s.
kill: If coaches require >30 min or external spreadsheets to author a mixed Strength + Conditioning week, simplify block templates before M03 polish.
---

## Scope
Deliver the `altis_coach` authoring workflow over `altis_programs`, `altis_club`, and `publish-program-week` Edge Function with optimistic concurrency (`version`) and mandatory non-medical banners on Mobility/Recovery tracks.
