# `plans/` — Execution Board Agent Rules

1. **WIP Caps (Hard Gate — Enforced by `check_docs`):**
   - Maximum **2** milestones with `status: now`.
   - Maximum **3** tasks with `status: now`.
   - Never promote a milestone or task to `now` until an active item is marked `done`, `killed`, or explicitly demoted to `next`/`blocked`.
2. **Task Card Contract (`plans/tasks/<AREA>-<n>.md`):**
   - Required frontmatter keys: `title`, `area` (`CORE|DATA|SYNC|AUTH|COACH|ATHL|UI|OPS`), `status` (`backlog|next|now|blocked|done|killed`), `rank` (integer: milestone hundred + step of 10, e.g., `M01` → `110, 120, 130`; `M02` → `210`), `needs` (list), `milestone` (`M01`–`M07`).
   - Required headings: `## Problem`, `## Change`, `## Done when`, `## Verify`.
3. **Milestone Contract (`plans/milestones/M0n-<slug>.md`):**
   - Required frontmatter keys: `title`, `milestone`, `horizon` (`H1|H2|H3`), `status`, `target`, `gate`, `kill`.
4. **Rolling Handoff (`plans/HANDOFF.md`):**
   - Keep strictly **< 8 KB**. Overwrite stale state rather than appending a changelog.
5. **Archiving (`plans/archive/INDEX.md`):**
   - Move `done` or `killed` files into `plans/archive/<YYYY-MM>/` and append a single summary row to `plans/archive/INDEX.md`.
6. **Separation from `docs/`:** Never put architectural truth exclusively in `plans/`; graduate durable design decisions to `docs/adrs/` or `docs/architecture/`.
