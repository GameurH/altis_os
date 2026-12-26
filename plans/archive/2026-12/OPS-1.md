---
title: Bootstrap Melos 8 workspace, package boundaries & unified verification gate
area: OPS
status: done
rank: 110
needs: []
milestone: M01
---

## Problem
Without a strict Melos monorepo layout and automated verification scripts, Flutter UI imports can leak into `altis_core`, formatting drifts, and doc/plan hygiene breaks across multi-agent sessions.

## Change
1. Configured Dart pub workspace + Melos 8 scripts (`check`, `check_docs`, `boundaries`, `format:check`, `coverage:core`) in root `pubspec.yaml` covering `apps/altis_athlete`, `apps/altis_coach`, `packages/altis_core`, `packages/altis_ui`, and all 7 `packages/modules/altis_*` packages.
2. Added strict `analysis_options.yaml`, `scripts/check_boundaries.sh`, `scripts/check.sh`, `scripts/check_coverage.py`, `scripts/check_docs.py`, and `.githooks/pre-commit`.
3. Added `.github/workflows/ci.yml` running `docs_and_plans` (including negative Flutter-import boundary probe), `flutter_and_dart` (`melos run check`, `melos run check_docs`, `melos run coverage:core`), and `supabase_db` (`supabase start`, `supabase db reset --local`, `supabase test db`, `supabase db advisors --local`).

## Done when
- `dart pub get` / `melos bootstrap` resolves all 11 workspace packages with zero warnings.
- `melos run check`, `melos run check_docs`, and `melos run coverage:core` exit `0`.
- `scripts/check_boundaries.sh` fails if `package:flutter` is added to `packages/altis_core/lib/`.

## Verify
```bash
melos bootstrap
melos run check
melos run check_docs
melos run coverage:core
```
