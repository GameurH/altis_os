---
title: Media Cues, Offline Prefetch & Multi-Club Hardening
milestone: M06
horizon: H2
status: backlog
target: Supabase Storage club-media buckets, <=15s form-cue clips with Wi-Fi LRU prefetch, add-l10n localization baseline, telemetry, and multi-club pen audit.
gate: 99.5% crash-free sessions; cached clips start in <200ms offline; independent RLS security audit finds 0 cross-tenant leaks across 5 onboarded clubs.
kill: If Storage egress exceeds $0.15/active athlete/month, enforce 720p/15s clip cap and aggressive device caching before growth.
---

## Scope
Harden media delivery, internationalization, observability, and multi-club tenancy verification before commercial expansion.
