---
name: product-spec
description: Scope an ALTIS feature PRD and decompose it into ranked atomic task cards while enforcing H1-H3 anti-bloat guardrails.
---

# `product-spec` Skill

## When to Use
Invoke when proposing a new ALTIS capability, updating a PRD in `docs/prds/`, or slicing a milestone into `plans/tasks/<AREA>-<n>.md` cards.

## Procedure
1. **Anti-Bloat Check:** Confirm the proposal fits `H1`–`H2` Club → Groups → Multi-Category Programs value. Reject social feeds, nutrition databases, wearable marketplaces, and billing suites into `M07` (`H3`) unless `M07`'s adoption entry gate is met.
2. **Domain Alignment:** Cross-check terminology against `docs/Glossary.md` and `docs/Context Brief.md`. Never introduce duplicate nouns or per-category workout tables.
3. **Non-Medical Check:** If the feature touches Mobility/Recovery or soreness/readiness, declare non-medical coaching boundaries explicitly.
4. **Author PRD:** Write or update `docs/prds/<Feature>.md` using exact frontmatter (`title`, `type: prd`, `status`, `updated`, `code_refs`, `related`) and headings (`Why / What / Rules / Where`), under 300 lines, with zero checklists or dates.
5. **Slice Atomic Tasks:** Create `plans/tasks/<AREA>-<n>.md` cards ranked in the target milestone's hundred in steps of 10 (`110`, `120`...) with `Problem / Change / Done when / Verify`. Respect WIP caps (max 2 `now` milestones, max 3 `now` tasks).
6. **Verify:** Run `melos run check_docs`.
