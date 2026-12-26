#!/usr/bin/env python3
"""ALTIS mechanical docs/ & plans/ governance validator (invoked by `melos run check_docs`)."""

from __future__ import annotations

import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
DOCS_DIR = ROOT / "docs"
PLANS_DIR = ROOT / "plans"

REQUIRED_DOC_KEYS = {"title", "type", "status", "updated", "code_refs", "related"}
VALID_DOC_TYPES = {"guide", "adr", "prd"}
VALID_DOC_STATUS = {"active", "superseded"}
REQUIRED_DOC_HEADINGS = ["## Why", "## What", "## Rules", "## Where"]

REQUIRED_TASK_KEYS = {"title", "area", "status", "rank", "needs", "milestone"}
VALID_AREAS = {"CORE", "DATA", "SYNC", "AUTH", "COACH", "ATHL", "UI", "OPS"}
VALID_TASK_STATUS = {"backlog", "next", "now", "blocked", "done", "killed"}
REQUIRED_TASK_HEADINGS = ["## Problem", "## Change", "## Done when", "## Verify"]

REQUIRED_MILESTONE_KEYS = {
    "title",
    "milestone",
    "horizon",
    "status",
    "target",
    "gate",
    "kill",
}
VALID_HORIZONS = {"H1", "H2", "H3"}

MAX_DOC_LINES = 300
MAX_HANDOFF_BYTES = 8192
MAX_NOW_MILESTONES = 2
MAX_NOW_TASKS = 3

errors: list[str] = []


def parse_frontmatter(path: pathlib.Path) -> tuple[dict[str, object], str]:
    text = path.read_text(encoding="utf-8")
    if not text.startswith("---\n"):
        errors.append(f"{path.relative_to(ROOT)}: missing YAML frontmatter block")
        return {}, text
    end = text.find("\n---\n", 4)
    if end == -1:
        errors.append(f"{path.relative_to(ROOT)}: unterminated YAML frontmatter block")
        return {}, text
    raw_fm = text[4:end]
    body = text[end + 5 :]

    data: dict[str, object] = {}
    current_list_key: str | None = None
    for line in raw_fm.splitlines():
        if not line.strip() or line.strip().startswith("#"):
            continue
        if line.startswith("  - ") or line.startswith("- "):
            if current_list_key is None:
                errors.append(f"{path.relative_to(ROOT)}: orphan YAML list item '{line}'")
                continue
            cast_list = data.setdefault(current_list_key, [])
            assert isinstance(cast_list, list)
            cast_list.append(line.split("- ", 1)[1].strip().strip("'\""))
            continue
        current_list_key = None
        if ":" not in line:
            errors.append(f"{path.relative_to(ROOT)}: malformed frontmatter line '{line}'")
            continue
        key, val = line.split(":", 1)
        key = key.strip()
        val = val.strip()
        if val == "":
            data[key] = []
            current_list_key = key
        elif val == "[]":
            data[key] = []
        else:
            data[key] = val.strip("'\"")
    return data, body


def check_docs() -> None:
    for path in sorted(DOCS_DIR.rglob("*.md")):
        rel = path.relative_to(ROOT)
        if path.name in {"README.md", "AGENTS.md"}:
            continue
        lines = path.read_text(encoding="utf-8").splitlines()
        if len(lines) > MAX_DOC_LINES:
            errors.append(f"{rel}: exceeds {MAX_DOC_LINES}-line cap ({len(lines)} lines)")

        fm, body = parse_frontmatter(path)
        missing = REQUIRED_DOC_KEYS - set(fm.keys())
        if missing:
            errors.append(f"{rel}: missing frontmatter keys: {sorted(missing)}")
        if fm.get("type") not in VALID_DOC_TYPES:
            errors.append(f"{rel}: invalid type '{fm.get('type')}'")
        if fm.get("status") not in VALID_DOC_STATUS:
            errors.append(f"{rel}: invalid status '{fm.get('status')}'")

        # Check code_refs exist in repo
        code_refs = fm.get("code_refs", [])
        if isinstance(code_refs, list):
            for ref in code_refs:
                if not (ROOT / ref).exists():
                    errors.append(f"{rel}: broken code_ref '{ref}'")
        related = fm.get("related", [])
        if isinstance(related, list):
            for ref in related:
                if not (ROOT / ref).exists():
                    errors.append(f"{rel}: broken related doc '{ref}'")

        # Check fixed headings in exact order
        positions = []
        for heading in REQUIRED_DOC_HEADINGS:
            idx = body.find(f"\n{heading}\n")
            if idx == -1 and not body.startswith(f"{heading}\n"):
                errors.append(f"{rel}: missing required heading '{heading}'")
            else:
                positions.append(0 if body.startswith(f"{heading}\n") else idx)
        if len(positions) == len(REQUIRED_DOC_HEADINGS) and positions != sorted(positions):
            errors.append(f"{rel}: headings must appear in exact order Why -> What -> Rules -> Where")

        # Forbid checklists or work-status leakage in docs/
        if re.search(r"^\s*-\s*\[[ xX]\]", body, re.MULTILINE):
            errors.append(f"{rel}: checklists are forbidden in docs/ (move work tracking to plans/)")
        if re.search(r"\bstatus:\s*(now|next|blocked|backlog)\b", body):
            errors.append(f"{rel}: work status leakage detected in docs/")


def check_plans() -> None:
    handoff = PLANS_DIR / "HANDOFF.md"
    if not handoff.exists():
        errors.append("plans/HANDOFF.md: missing required handoff relay")
    else:
        size = handoff.stat().st_size
        if size > MAX_HANDOFF_BYTES:
            errors.append(f"plans/HANDOFF.md: exceeds 8 KB cap ({size} bytes)")

    for required in ("Board.base", "Roadmap.base", "AGENTS.md", "archive/INDEX.md"):
        if not (PLANS_DIR / required).exists():
            errors.append(f"plans/{required}: missing required plans/ artifact")

    now_milestones = 0
    for path in sorted((PLANS_DIR / "milestones").glob("*.md")):
        rel = path.relative_to(ROOT)
        fm, _ = parse_frontmatter(path)
        missing = REQUIRED_MILESTONE_KEYS - set(fm.keys())
        if missing:
            errors.append(f"{rel}: missing milestone keys {sorted(missing)}")
        if fm.get("horizon") not in VALID_HORIZONS:
            errors.append(f"{rel}: invalid horizon '{fm.get('horizon')}'")
        if fm.get("status") == "now":
            now_milestones += 1

    if now_milestones > MAX_NOW_MILESTONES:
        errors.append(
            f"plans/milestones/: WIP cap exceeded ({now_milestones} 'now' milestones; max {MAX_NOW_MILESTONES})"
        )

    now_tasks = 0
    for path in sorted((PLANS_DIR / "tasks").glob("*.md")):
        rel = path.relative_to(ROOT)
        fm, body = parse_frontmatter(path)
        missing = REQUIRED_TASK_KEYS - set(fm.keys())
        if missing:
            errors.append(f"{rel}: missing task keys {sorted(missing)}")
        if fm.get("area") not in VALID_AREAS:
            errors.append(f"{rel}: invalid area '{fm.get('area')}'")
        if fm.get("status") not in VALID_TASK_STATUS:
            errors.append(f"{rel}: invalid status '{fm.get('status')}'")
        try:
            rank = int(str(fm.get("rank", "")))
            ms = str(fm.get("milestone", ""))
            if ms.startswith("M") and ms[1:].isdigit():
                expected_hundred = int(ms[1:]) * 100
                if not (expected_hundred <= rank < expected_hundred + 100):
                    errors.append(
                        f"{rel}: rank {rank} must fall in milestone {ms} hundred ({expected_hundred}..{expected_hundred + 99})"
                    )
        except ValueError:
            errors.append(f"{rel}: rank must be an integer")

        for heading in REQUIRED_TASK_HEADINGS:
            if f"\n{heading}\n" not in body and not body.startswith(f"{heading}\n"):
                errors.append(f"{rel}: missing required task heading '{heading}'")

        if fm.get("status") == "now":
            now_tasks += 1

    if now_tasks > MAX_NOW_TASKS:
        errors.append(
            f"plans/tasks/: WIP cap exceeded ({now_tasks} 'now' tasks; max {MAX_NOW_TASKS})"
        )


def main() -> int:
    check_docs()
    check_plans()
    if errors:
        print("check_docs FAILED:", file=sys.stderr)
        for err in errors:
            print(f"  - {err}", file=sys.stderr)
        return 1
    print("OK: docs/ templates, code_refs, line caps, plans/ WIP caps, and HANDOFF.md verified.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
