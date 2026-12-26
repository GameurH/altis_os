---
title: Running Verification Gates
type: guide
status: active
updated: 2026-12-26
code_refs:
  - pubspec.yaml
  - .github/workflows/ci.yml
  - scripts/check.sh
  - scripts/check_boundaries.sh
  - scripts/check_coverage.py
  - scripts/check_docs.py
  - scripts/smoke_offline_sync.sh
  - scripts/smoke_coach_publish.sh
  - packages/modules/altis_session/test/offline_hybrid_smoke_test.dart
  - packages/modules/altis_programs/test/coach_publish_e2e_smoke_test.dart
  - .githooks/pre-commit
related:
  - docs/architecture/Agent Workflow and Skills.md
  - docs/adrs/004-melos-monorepo-boundaries.md
---

## Why
A single, deterministic verification gate guarantees that formatting, static analysis, pure-Dart boundaries, tests, RLS policies, documentation templates, and WIP caps stay green before any task is marked complete.

## What
ALTIS exposes canonical workspace scripts via Melos 8 (`pubspec.yaml`) and runs them automatically in GitHub Actions (`.github/workflows/ci.yml`):
- **`melos run check`** (`scripts/check.sh`):
  1. Verifies Dart formatting (`dart format --output=none --set-exit-if-changed apps packages`).
  2. Runs `scripts/check_boundaries.sh` to guarantee `altis_core` has zero Flutter/Supabase/Drift imports and `altis_ui` has zero backend/module imports.
  3. Runs `dart analyze --fatal-infos apps packages` across all workspace packages.
  4. Runs pure-Dart and Flutter test suites across all workspace packages.
  5. When Docker & Supabase CLI are running locally or in CI, runs `supabase test db`, `supabase db advisors --local`, `scripts/smoke_offline_sync.sh` (`offline_hybrid_smoke_test.dart` against live Postgres + RLS), and `scripts/smoke_coach_publish.sh` (`coach_publish_e2e_smoke_test.dart` verifying 5-day hybrid publishing, `422`/`409` guards, and `<3s` hydrated Drift pull).
- **`melos run coverage:core`** (`scripts/check_coverage.py`): Enforces ≥90% pure-Dart line coverage on `packages/altis_core`.
- **`melos run check_docs`** (`scripts/check_docs.py`):
  1. Validates `docs/` frontmatter keys, `Why / What / Rules / Where` headings, ~300-line cap, existing `code_refs`, and zero checklist/status leakage.
  2. Validates `plans/` task/milestone schemas, WIP limits (≤2 `now` milestones, ≤3 `now` tasks), and `plans/HANDOFF.md` size (<8 KB).

## Rules
- Enable repo git hooks once per clone via `git config core.hooksPath .githooks`.
- Both `melos run check` and `melos run check_docs` MUST exit `0` locally and in GitHub Actions CI before merging any pull request.

## Where
- Melos script definitions & CI workflow: `pubspec.yaml`, `.github/workflows/ci.yml`
- Gate scripts & pre-commit hook: `scripts/check.sh`, `scripts/check_boundaries.sh`, `scripts/check_coverage.py`, `scripts/check_docs.py`, `.githooks/pre-commit`
