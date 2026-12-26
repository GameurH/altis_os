#!/usr/bin/env bash
set -euo pipefail

echo "==> [1/5] Dart format check"
dart format --output=none --set-exit-if-changed apps packages

echo "==> [2/5] Package & symlink boundary check"
bash scripts/check_boundaries.sh

echo "==> [3/5] Static analysis across workspace"
dart analyze --fatal-infos apps packages

echo "==> [4/5] Running Dart & Flutter unit/widget tests"
dart test packages/altis_core/test
dart test packages/modules/altis_auth/test
dart test packages/modules/altis_club/test
dart test packages/modules/altis_programs/test
dart test packages/modules/altis_session/test
dart test packages/modules/altis_sync/test
(cd packages/altis_ui && flutter test)
(cd apps/altis_athlete && flutter test)
(cd apps/altis_coach && flutter test)

echo "==> [5/5] Supabase local DB gate (runs when local Supabase stack is active)"
if command -v supabase >/dev/null 2>&1 && supabase status >/dev/null 2>&1; then
  if ! command -v jq >/dev/null 2>&1; then
    echo "ERROR: jq is required to enforce the strict supabase db advisors gate." >&2
    exit 1
  fi
  supabase test db
  ADVISORS_ERR="$(mktemp)"
  ADVISORS_JSON="$(supabase db advisors --local 2>"$ADVISORS_ERR")"
  cat "$ADVISORS_ERR" >&2
  echo "$ADVISORS_JSON"
  if [ -z "${ADVISORS_JSON//[[:space:]]/}" ]; then
    grep -qi 'No issues found' "$ADVISORS_ERR"
  else
    echo "$ADVISORS_JSON" | jq -e '
      type == "array" and
      ([.[] | select((.level // "" | ascii_upcase) | IN("ERROR", "WARN", "WARNING"))] | length == 0)
    ' >/dev/null
  fi
  rm -f "$ADVISORS_ERR"
else
  echo "INFO: Local Supabase stack not active in this environment; skipping live DB checks (run 'supabase start && supabase db reset --local && supabase test db' locally or in CI)."
fi

echo "OK: ALTIS single verification gate passed."
