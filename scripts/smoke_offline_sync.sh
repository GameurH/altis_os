#!/usr/bin/env bash
set -euo pipefail

# End-to-end OPS-2 smoke test against a live local Supabase stack:
#   1. Verifies deterministic Apex Hybrid Athletic Club seed counts.
#   2. Creates ephemeral Apex + isolated Other-Club athletes via GoTrue admin API.
#   3. Runs offline_hybrid_smoke_test.dart (double flush replay -> 0 duplicates, 0 cross-club reads).

for tool in supabase curl jq dart; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    echo "ERROR: Required tool '$tool' not found." >&2
    exit 1
  fi
done

eval "$(supabase status -o env)"
SUPABASE_URL="${API_URL:-}"
SUPABASE_PUBLISHABLE_KEY="${PUBLISHABLE_KEY:-${ANON_KEY:-}}"
SERVICE_KEY="${SERVICE_ROLE_KEY:-${SECRET_KEY:-}}"

if [ -z "$SUPABASE_URL" ] || [ -z "$SUPABASE_PUBLISHABLE_KEY" ] || [ -z "$SERVICE_KEY" ]; then
  echo "ERROR: Missing local Supabase env vars from 'supabase status -o env'." >&2
  exit 1
fi

APEX_CLUB_ID="01940000-0000-7000-8000-000000000001"
APEX_GROUP_ID="01940000-0000-7000-8000-000000000101"
OTHER_CLUB_ID="01940000-0000-7000-8000-000000000099"
OTHER_GROUP_ID="01940000-0000-7000-8000-000000000199"

assert_count() {
  local table="$1"
  local query="$2"
  local expected="$3"
  local actual
  actual="$(curl -fsS \
    -H "apikey: $SERVICE_KEY" \
    -H "Authorization: Bearer $SERVICE_KEY" \
    "${SUPABASE_URL}/rest/v1/${table}?select=id${query}" | jq 'length')"
  if [ "$actual" -ne "$expected" ]; then
    echo "ERROR: Seed assertion failed for ${table}${query}: expected ${expected}, got ${actual}" >&2
    exit 1
  fi
  echo "OK: ${table}${query} count == ${expected}"
}

echo "==> [1/3] Verifying deterministic Apex Hybrid Athletic Club seed"
assert_count "clubs" "&id=eq.${APEX_CLUB_ID}" 1
assert_count "training_groups" "&club_id=eq.${APEX_CLUB_ID}" 3
assert_count "exercises" "&club_id=is.null" 4
assert_count "programs" "&club_id=eq.${APEX_CLUB_ID}" 2
assert_count "workout_blocks" "&club_id=eq.${APEX_CLUB_ID}" 3
assert_count "block_items" "&club_id=eq.${APEX_CLUB_ID}" 3
assert_count "program_assignments" "&club_id=eq.${APEX_CLUB_ID}" 3

echo "==> [2/3] Creating ephemeral Apex & Other-Club test athletes"
RUN_SUFFIX="$(date +%s)-$$"
APEX_EMAIL="athlete-apex-${RUN_SUFFIX}@altis.local"
OTHER_EMAIL="athlete-other-${RUN_SUFFIX}@altis.local"
TEST_PASSWORD="SmokeTest-${RUN_SUFFIX}!"

create_user() {
  local email="$1"
  curl -fsS -X POST "${SUPABASE_URL}/auth/v1/admin/users" \
    -H "apikey: $SERVICE_KEY" \
    -H "Authorization: Bearer $SERVICE_KEY" \
    -H "Content-Type: application/json" \
    -d "{\"email\":\"${email}\",\"password\":\"${TEST_PASSWORD}\",\"email_confirm\":true}" \
    | jq -r '.id'
}

sign_in_jwt() {
  local email="$1"
  curl -fsS -X POST "${SUPABASE_URL}/auth/v1/token?grant_type=password" \
    -H "apikey: $SUPABASE_PUBLISHABLE_KEY" \
    -H "Content-Type: application/json" \
    -d "{\"email\":\"${email}\",\"password\":\"${TEST_PASSWORD}\"}" \
    | jq -r '.access_token'
}

ATHLETE_ID="$(create_user "$APEX_EMAIL")"
OTHER_ID="$(create_user "$OTHER_EMAIL")"

# Provision isolated second club + memberships via service_role REST
curl -fsS -X POST "${SUPABASE_URL}/rest/v1/clubs" \
  -H "apikey: $SERVICE_KEY" -H "Authorization: Bearer $SERVICE_KEY" \
  -H "Content-Type: application/json" -H "Prefer: resolution=merge-duplicates" \
  -d "{\"id\":\"${OTHER_CLUB_ID}\",\"slug\":\"smoke-other-${RUN_SUFFIX}\",\"name\":\"Other Isolated Club\"}" >/dev/null

curl -fsS -X POST "${SUPABASE_URL}/rest/v1/training_groups" \
  -H "apikey: $SERVICE_KEY" -H "Authorization: Bearer $SERVICE_KEY" \
  -H "Content-Type: application/json" -H "Prefer: resolution=merge-duplicates" \
  -d "{\"id\":\"${OTHER_GROUP_ID}\",\"club_id\":\"${OTHER_CLUB_ID}\",\"name\":\"Other Group\"}" >/dev/null

curl -fsS -X POST "${SUPABASE_URL}/rest/v1/club_memberships" \
  -H "apikey: $SERVICE_KEY" -H "Authorization: Bearer $SERVICE_KEY" \
  -H "Content-Type: application/json" \
  -d "[{\"club_id\":\"${APEX_CLUB_ID}\",\"user_id\":\"${ATHLETE_ID}\",\"role\":\"athlete\",\"status\":\"active\"},{\"club_id\":\"${OTHER_CLUB_ID}\",\"user_id\":\"${OTHER_ID}\",\"role\":\"athlete\",\"status\":\"active\"}]" >/dev/null

curl -fsS -X POST "${SUPABASE_URL}/rest/v1/group_memberships" \
  -H "apikey: $SERVICE_KEY" -H "Authorization: Bearer $SERVICE_KEY" \
  -H "Content-Type: application/json" \
  -d "[{\"club_id\":\"${APEX_CLUB_ID}\",\"group_id\":\"${APEX_GROUP_ID}\",\"user_id\":\"${ATHLETE_ID}\",\"group_role\":\"athlete\",\"assigned_tier\":\"performance\"},{\"club_id\":\"${OTHER_CLUB_ID}\",\"group_id\":\"${OTHER_GROUP_ID}\",\"user_id\":\"${OTHER_ID}\",\"group_role\":\"athlete\",\"assigned_tier\":\"performance\"}]" >/dev/null

ATHLETE_JWT="$(sign_in_jwt "$APEX_EMAIL")"
OTHER_JWT="$(sign_in_jwt "$OTHER_EMAIL")"

echo "==> [3/3] Running live offline-to-Supabase hybrid workout smoke test"
SUPABASE_URL="$SUPABASE_URL" \
SUPABASE_PUBLISHABLE_KEY="$SUPABASE_PUBLISHABLE_KEY" \
SMOKE_ATHLETE_JWT="$ATHLETE_JWT" \
SMOKE_ATHLETE_ID="$ATHLETE_ID" \
SMOKE_OTHER_CLUB_JWT="$OTHER_JWT" \
dart test packages/modules/altis_session/test/offline_hybrid_smoke_test.dart

echo "OK: OPS-2 live offline-to-Supabase smoke test passed."
