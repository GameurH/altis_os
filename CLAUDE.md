@AGENTS.md

## Claude-Specific Runtime Notes
- `SessionStart` hook prints `plans/HANDOFF.md` automatically; do not re-read unchanged archive files.
- Canonical skills live in `.agents/skills/` and are symlinked into `.claude/skills/`; never duplicate skill definitions.
