# ALTIS Plans Archive Index

Append one row per completed or killed milestone/task after moving its markdown file into `plans/archive/<YYYY-MM>/`.

| ID | Type | Outcome | Date | Key Commit / PR | Notes / Follow-up |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `CORE-1` | Task (`M01`) | `done` | `2026-12-26` | `PR #1` (`5ef44c9`) | Pure-Dart polymorphic engine, entities (`toRowJson` Postgres parity), `ScalingResolver`, 97.4% coverage, adversarial-review PASS. Unblocks `SYNC-1` (once `DATA-1` DB gate passes). |
| `OPS-1` | Task (`M01`) | `done` | `2026-12-26` | `feat/ops-1-ci-workflow` | Melos 8 workspace, boundary/doc/coverage gates, pre-commit hook, and GitHub Actions CI (`docs_and_plans`, `flutter_and_dart`, `supabase_db`). Unblocks `UI-1` and live Postgres verification for `DATA-1`/`DATA-2`. |
