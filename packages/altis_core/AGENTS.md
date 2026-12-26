# `packages/altis_core/` — Folder-Scoped Agent Rules

1. **Pure Dart Invariant (Mechanically Enforced):** Never import `package:flutter/*`, `supabase_flutter`, `drift`, or any platform channel library. `scripts/check_boundaries.sh` rejects any violation.
2. **Exhaustive Polymorphic Unions:** Model every `Prescription`, `MetricResult`, and `BlockTimerConfig` variant as a `sealed` subtype with mandatory `schema_v` validation.
3. **Domain Precision:** Keep enum wire values synchronized 1:1 with `docs/Glossary.md` and Postgres `CHECK` constraints in `supabase/migrations/`.
4. **Coverage Floor:** Every new engine rule, rounding calculation, or codec must ship with pure-Dart unit tests in `packages/altis_core/test/`.
