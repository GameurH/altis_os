#!/usr/bin/env python3
"""Measure pure-Dart line coverage for packages/altis_core and enforce the >=90% M01 gate."""

from __future__ import annotations

import json
import pathlib
import shutil
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
COV_DIR = ROOT / "coverage" / "altis_core"
MIN_COVERAGE_PCT = 90.0


def main() -> int:
    if COV_DIR.exists():
        shutil.rmtree(COV_DIR)

    cmd = [
        "dart",
        "test",
        f"--coverage={COV_DIR}",
        "packages/altis_core/test/",
    ]
    res = subprocess.run(cmd, cwd=ROOT)
    if res.returncode != 0:
        return res.returncode

    hit_lines: dict[str, dict[int, int]] = {}
    for path in COV_DIR.rglob("*.json"):
        data = json.loads(path.read_text(encoding="utf-8"))
        for entry in data.get("coverage", []):
            src = entry.get("source", "")
            if "altis_core/" not in src or "/test/" in src:
                continue
            hits = entry.get("hits", [])
            file_hits = hit_lines.setdefault(src, {})
            for i in range(0, len(hits), 2):
                line, count = int(hits[i]), int(hits[i + 1])
                file_hits[line] = file_hits.get(line, 0) + count

    shutil.rmtree(COV_DIR.parent, ignore_errors=True)

    total = 0
    covered = 0
    for src in sorted(hit_lines):
        lines = hit_lines[src]
        t = len(lines)
        c = sum(1 for v in lines.values() if v > 0)
        total += t
        covered += c
        pct_file = (c / t * 100.0) if t else 100.0
        print(f"  {c:3d}/{t:3d} ({pct_file:5.1f}%)  {src}")

    if total == 0:
        print("ERROR: No altis_core coverage data collected.", file=sys.stderr)
        return 1

    pct = covered / total * 100.0
    print(f"TOTAL altis_core line coverage: {covered}/{total} ({pct:.1f}%)")
    if pct < MIN_COVERAGE_PCT:
        print(
            f"ERROR: Coverage {pct:.1f}% is below required {MIN_COVERAGE_PCT:.1f}% threshold.",
            file=sys.stderr,
        )
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
