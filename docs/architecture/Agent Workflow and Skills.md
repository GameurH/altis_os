---
title: Agent Workflow and Skills
type: guide
status: active
updated: 2026-12-26
code_refs:
  - AGENTS.md
  - CLAUDE.md
  - .agents/skills/
  - .claude/settings.json
  - .githooks/pre-commit
related:
  - docs/Context Brief.md
  - docs/guides/Running Verification Gates.md
---

## Why
Large monorepos degrade rapidly when architectural invariants rely solely on developer memory. ALTIS encodes its governance, domain rules, and verification gates into a 4-layer AI-native harness so humans and AI coding agents execute safely, consistently, and repeatably.

## What
The harness is structured into four escalating layers:
- **Layer 1 (Root Contract):** `AGENTS.md` and `CLAUDE.md` (`@AGENTS.md`) state non-negotiable architectural invariants, secrets hygiene, and the unified verification gate (`melos run check` + `melos run check_docs`).
- **Layer 2 (Folder-Scoped `AGENTS.md`):** Subtree contracts in `plans/`, `docs/`, `apps/`, `packages/altis_core/`, `packages/altis_ui/`, and `supabase/` keep rules localized where edits happen.
- **Layer 3 (Canonical Skills):** Eight workflow playbooks in `.agents/skills/<name>/SKILL.md` (symlinked to `.claude/skills/`) covering product specs, vertical features, Supabase schema/RLS, polymorphic engine changes, Flutter UI, l10n, offline sync, and read-only adversarial reviews.
- **Layer 4 (Mechanical Guards):** `.claude/settings.json` (`SessionStart` handoff relay + secret/destructive command denies), `.githooks/pre-commit`, `scripts/check_boundaries.sh`, `scripts/check.sh`, and `scripts/check_docs.py`.

## Rules
- Maintain canonical skills exclusively in `.agents/skills/`; keep `.claude/skills` as a symlink so skills never drift.
- Treat `adversarial-review` as strictly read-only—never edit files while running an adversarial review pass.
- Update `plans/HANDOFF.md` (<8 KB) before finishing any multi-step session so the next `SessionStart` hook resumes cleanly.

## Where
- Root contracts: `AGENTS.md`, `CLAUDE.md`
- Skills catalog & Claude symlink: `.agents/skills/`, `.claude/skills`
- Mechanical hooks & gates: `.claude/settings.json`, `.githooks/pre-commit`, `scripts/`
