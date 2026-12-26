# ALTIS (`altis_os`)

Multi-group athletic club workout platform built with **Flutter (Melos monorepo)** and **Supabase**.

- **Architecture & Product Anchor:** [docs/Context Brief.md](docs/Context%20Brief.md)
- **Canonical Vocabulary:** [docs/Glossary.md](docs/Glossary.md)
- **Execution Board & Milestones:** [plans/HANDOFF.md](plans/HANDOFF.md)
- **AI Agent Contract:** [AGENTS.md](AGENTS.md)

## Quick Start

```bash
# 1. Configure local secrets (never commit .env)
cp .env.example .env

# 2. Activate git pre-commit hook
git config core.hooksPath .githooks

# 3. Bootstrap workspace packages
dart pub get

# 4. Run full verification gate
melos run check
melos run check_docs
```

## M01 Locked Defaults
- **Primary Pilot Discipline:** Multi-Discipline Strength & Conditioning / Hybrid Athletic Club (`Rx`, `Performance`, `Foundations`).
- **Tenancy Posture:** Multi-club `club_id` + RLS schema from Day 1 with operator-provisioned single-club onboarding UX in `M01`.
