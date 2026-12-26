# `docs/` — Folder-Scoped Agent Rules

1. **Strict Separation:** Never write checklists (`- [ ]`), task status labels (`now`, `next`, `blocked`), milestone schedules, or planned delivery dates in `docs/`. All work tracking lives in `plans/`.
2. **Uniform Template:** Every document under `docs/` (excluding `README.md` and this `AGENTS.md`) MUST include:
   - YAML frontmatter keys: `title`, `type` (`guide|adr|prd`), `status` (`active|superseded`), `updated` (`YYYY-MM-DD`), `code_refs` (list of existing repo paths), `related` (list of related doc paths).
   - Fixed top-level headings in exact order: `## Why`, `## What`, `## Rules`, `## Where`.
3. **Line Cap & Single Fact:** Keep every document under 300 lines. Store each canonical fact in one document and link via `related`.
4. **ADR Immutability:** Never alter the decision of an accepted ADR. Create `docs/adrs/NNN-new-slug.md`, mark the previous ADR `status: superseded`, and cross-link them.
5. **Verification:** Run `melos run check_docs` after editing any file in `docs/`.
