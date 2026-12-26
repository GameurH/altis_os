---
title: Offline-First Athlete Runner & Idempotent Sync
milestone: M03
horizon: H1
status: next
target: altis_athlete daily schedule, integrated rest/EMOM/AMRAP/interval timers, <=2-tap set/round logger, offline outbox sync, and crash recovery.
gate: Execute a 45-min hybrid workout in airplane mode on iOS & Android, force-kill app mid-block, reopen with 0 lost sets, reconnect under 3 retry storms with 0 duplicate set_logs.
kill: If median set logging exceeds 2 taps / 1.5s or fault-injection tests drop/duplicate any log, block pilot club onboarding.
---

## Scope
Deliver the `altis_athlete` gym-floor execution experience backed by Drift/SQLite + `altis_sync` outbox and `altis_ui` high-contrast dark theme.
