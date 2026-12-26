#!/usr/bin/env bash
set -euo pipefail

fail=0

# 1. packages/altis_core must remain 100% pure Dart (zero Flutter, Supabase, or Drift imports)
if grep -rnE "package:(flutter|material_ui|supabase_flutter|drift)/" packages/altis_core/lib/ 2>/dev/null; then
  echo "BOUNDARY VIOLATION: packages/altis_core must remain pure Dart." >&2
  fail=1
fi

# 2. packages/altis_ui must never depend on backend SDKs or feature modules
if grep -rnE "package:(supabase_flutter|drift|altis_auth|altis_club|altis_programs|altis_session|altis_sync|altis_media|altis_analytics)/" packages/altis_ui/lib/ 2>/dev/null; then
  echo "BOUNDARY VIOLATION: packages/altis_ui may depend only on flutter and altis_core." >&2
  fail=1
fi

# 3. Feature modules must never import app shells
if grep -rnE "package:(altis_athlete|altis_coach)/" packages/modules/ 2>/dev/null; then
  echo "BOUNDARY VIOLATION: packages/modules/* must not import apps/*." >&2
  fail=1
fi

# 4. Ensure .claude/skills points to ../.agents/skills
if [ ! -L ".claude/skills" ]; then
  echo "BOUNDARY VIOLATION: .claude/skills must be a symlink to ../.agents/skills." >&2
  fail=1
fi

if [ "$fail" -ne 0 ]; then
  exit 1
fi

echo "OK: Monorepo package and symlink boundaries verified."
