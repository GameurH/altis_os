---
title: Athlete Gym-Floor Runner PRD
type: prd
status: active
updated: 2026-12-26
code_refs:
  - apps/altis_athlete/lib/main.dart
  - packages/modules/altis_session/lib/altis_session.dart
  - packages/modules/altis_sync/lib/altis_sync.dart
related:
  - docs/Context Brief.md
  - docs/architecture/Offline Sync Protocol.md
  - docs/architecture/Design System Layers.md
---

## Why
Between heavy sets or mid-EMOM, athletes have seconds—not minutes—to read target loads, start timers, and log completed work, often inside gyms with zero reliable cellular reception.

## What
Core capabilities for Athletes in `altis_athlete`:
- **Instant Today View:** Displays active group workout(s) from local Drift cache with 1-tap optional readiness/soreness check-in and tier toggle (`rx`, `performance`, `foundations`).
- **Auto-Scaled Prescriptions:** Resolves `%1RM` targets against `athlete_benchmarks` using club plate increments (`2.5 kg` / `5.0 lb`) and weekly `deload_factor`.
- **Integrated Timers & ≤2-Tap Logging:** Unified rest countdown, EMOM, AMRAP, For Time, and Interval timers paired with ≥48dp `AltisMetricStepper` inputs and cached exercise cues/≤15s clips.
- **Zero-Loss Offline Sync:** Every logged set commits locally first with a deterministic `idempotency_key` and flushes transparently to Supabase upon reconnect.

## Rules
- Workout start, timer ticks, cue playback (cached), and set logging MUST never wait on network requests.
- Optional readiness check-ins MUST never block starting a workout.
- Any Mobility/Recovery session MUST present `NonMedicalBoundaryBanner` and treat athlete discomfort flags strictly as non-medical coaching cues.

## Where
- Athlete Flutter shell: `apps/altis_athlete/`
- Session logger & offline sync modules: `packages/modules/altis_session/`, `packages/modules/altis_sync/`
- Gym-floor UI primitives: `packages/altis_ui/lib/src/`
