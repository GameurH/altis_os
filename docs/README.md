# ALTIS Documentation Index

`docs/` records **how ALTIS works and why it was designed that way**. All work tracking, priorities, milestones, and checklists live exclusively in `plans/`.

## Place → Write → Keep
1. **Place:**
   - System & domain guides → `docs/architecture/` or `docs/guides/` (`type: guide`)
   - Architectural decisions → `docs/adrs/NNN-slug.md` (`type: adr`)
   - Product requirements → `docs/prds/` (`type: prd`)
2. **Write:** Every doc uses the uniform frontmatter (`title`, `type`, `status`, `updated`, `code_refs`, `related`), fixed headings (`Why / What / Rules / Where`), stays under ~300 lines, keeps one fact in one place, and contains zero checklists, statuses, or planned dates.
3. **Keep:** Update `code_refs` and `updated` in the same PR as code changes. Never rewrite a historical ADR—supersede it with `status: superseded` and link the replacement. Verify with `melos run check_docs`.

## Core Docs
- [Context Brief](Context%20Brief.md)
- [Glossary](Glossary.md)

## Architecture
- [Polymorphic Workout Engine](architecture/Polymorphic%20Workout%20Engine.md)
- [Offline Sync Protocol](architecture/Offline%20Sync%20Protocol.md)
- [Tenancy and RLS Model](architecture/Tenancy%20and%20RLS%20Model.md)
- [Design System Layers](architecture/Design%20System%20Layers.md)
- [Agent Workflow and Skills](architecture/Agent%20Workflow%20and%20Skills.md)

## ADRs
- [ADR-001: Polymorphic Workout Engine](adrs/001-polymorphic-workout-engine.md)
- [ADR-002: Offline-First Supabase Sync](adrs/002-offline-first-supabase-sync.md)
- [ADR-003: RLS Multi-Tenant Isolation](adrs/003-rls-multi-tenant-isolation.md)
- [ADR-004: Melos Monorepo Boundaries](adrs/004-melos-monorepo-boundaries.md)
- [ADR-005: altis_ui Design System Layers](adrs/005-altis-ui-design-system-layers.md)

## PRDs & Guides
- [Coach Studio Programming PRD](prds/Coach%20Studio%20Programming.md)
- [Athlete Gym-Floor Runner PRD](prds/Athlete%20Gym-Floor%20Runner.md)
- [Local Supabase Development Guide](guides/Local%20Supabase%20Development.md)
- [Running Verification Gates](guides/Running%20Verification%20Gates.md)
