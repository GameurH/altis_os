---
title: Bootstrap Melos 8 workspace, package boundaries & unified verification gate
area: OPS
status: now
rank: 110
needs: []
milestone: M01
---

## Problem
Without a strict Melos monorepo layout and automated verification scripts, Flutter UI imports can leak into `altis_core`, formatting drifts, and doc/plan hygiene breaks across multi-agent sessions.

## Change
1. Configure Dart pub workspace + Melos 8 scripts (`check`, `check_docs`, `boundaries`, `format:check`) in root `pubspec.yaml` covering `apps/altis_athlete`, `apps/altis_coach`, `packages/altis_core`, `packages/altis_ui`, and all 7 `packages/modules/altis_*` packages.
2. Add strict `analysis_options.yaml` shared by every package, plus `scripts/check_boundaries.sh`, `scripts/check.sh`, `scripts/check_docs.py`, and `.githooks/pre-commit`.
3. Add GitHub Actions CI workflow running `melos run check` and `melos run check_docs` on every pull request.

## Done when
- `dart pub get` resolves all 11 workspace packages with zero warnings.
- `melos run check` and `melos run check_docs` exit `0`.
- `scripts/check_boundaries.sh` fails if `package:flutter` is added to `packages/altis_core/lib/`.

## Verify
```bash
dart pub get
melos run check
melos run check_docs
```
