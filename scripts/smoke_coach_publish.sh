#!/usr/bin/env bash
set -euo pipefail

# End-to-end M02 COACH-4 smoke test against a live local Supabase stack:
#   1. Ensures `publish-program-week` Edge Function is reachable on /functions/v1.
#   2. Creates ephemeral Apex head_coach, Apex athlete, and isolated Other-Club athlete.
#   3. Runs coach_publish_e2e_smoke_test.dart (5-day hybrid publish for 2 groups,
#      422 non-medical ack guard, 409 stale-version rejection, <3s hydrated Drift pull,
#      and 0 cross-club reads under RLS).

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
OTHER_CLUB_ID="01940000-0000-7000-8000-000000000098"
OTHER_GROUP_ID="01940000-0000-7000-8000-000000000198"

FUNCTIONS_PID=""
FUNCTIONS_LOG=""
cleanup() {
  if [ -n "$FUNCTIONS_PID" ] && kill -0 "$FUNCTIONS_PID" >/dev/null 2>&1; then
    kill "$FUNCTIONS_PID" >/dev/null 2>&1 || true
    wait "$FUNCTIONS_PID" >/dev/null 2>&1 || true
  fi
  if [ -n "$FUNCTIONS_LOG" ] && [ -f "$FUNCTIONS_LOG" ]; then
    rm -f "$FUNCTIONS_LOG"
  fi
}
trap cleanup EXIT

probe_function_status() {
  curl -sS -o /dev/null -w "%{http_code}" -X POST \
    "${SUPABASE_URL}/functions/v1/publish-program-week" \
    -H "Content-Type: application/json" \
    -d '{}' || echo "000"
}

echo "==> [1/3] Checking publish-program-week Edge Function availability"
STATUS="$(probe_function_status)"
if [ "$STATUS" != "401" ]; then
  echo "INFO: publish-program-week returned HTTP ${STATUS}; starting 'supabase functions serve'..."
  FUNCTIONS_LOG="$(mktemp)"
  supabase functions serve publish-program-week --no-verify-jwt >"$FUNCTIONS_LOG" 2>&1 &
  FUNCTIONS_PID=$!
  READY=0
  for _ in $(seq 1 30); do
    STATUS="$(probe_function_status)"
    if [ "$STATUS" = "401" ]; then
      READY=1
      break
    fi
    sleep 1
  done
  if [ "$READY" -ne 1 ]; then
    echo "ERROR: publish-program-week failed to become ready (last HTTP ${STATUS})." >&2
    cat "$FUNCTIONS_LOG" >&2 || true
    exit 1
  fi
fi
echo "OK: publish-program-week ready (unauthenticated probe returned HTTP 401)."

echo "==> [2/3] Creating ephemeral Apex head_coach, Apex athlete & Other-Club athlete"
RUN_SUFFIX="$(date +%s)-$$"
COACH_EMAIL="coach-apex-${RUN_SUFFIX}@altis.local"
ATHLETE_EMAIL="athlete-apex-pub-${RUN_SUFFIX}@altis.local"
OTHER_EMAIL="athlete-other-pub-${RUN_SUFFIX}@altis.local"
TEST_PASSWORD="SmokePublish-${RUN_SUFFIX}!"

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

COACH_ID="$(create_user "$COACH_EMAIL")"
ATHLETE_ID="$(create_user "$ATHLETE_EMAIL")"
OTHER_ID="$(create_user "$OTHER_EMAIL")"

curl -fsS -X POST "${SUPABASE_URL}/rest/v1/clubs" \
  -H "apikey: $SERVICE_KEY" -H "Authorization: Bearer $SERVICE_KEY" \
  -H "Content-Type: application/json" -H "Prefer: resolution=merge-duplicates" \
  -d "{\"id\":\"${OTHER_CLUB_ID}\",\"slug\":\"smoke-pub-other-${RUN_SUFFIX}\",\"name\":\"Other Publish Club\"}" >/dev/null

curl -fsS -X POST "${SUPABASE_URL}/rest/v1/training_groups" \
  -H "apikey: $SERVICE_KEY" -H "Authorization: Bearer $SERVICE_KEY" \
  -H "Content-Type: application/json" -H "Prefer: resolution=merge-duplicates" \
  -d "{\"id\":\"${OTHER_GROUP_ID}\",\"club_id\":\"${OTHER_CLUB_ID}\",\"name\":\"Other Publish Group\"}" >/dev/null

curl -fsS -X POST "${SUPABASE_URL}/rest/v1/club_memberships" \
  -H "apikey: $SERVICE_KEY" -H "Authorization: Bearer $SERVICE_KEY" \
  -H "Content-Type: application/json" \
  -d "[{\"club_id\":\"${APEX_CLUB_ID}\",\"user_id\":\"${COACH_ID}\",\"role\":\"head_coach\",\"status\":\"active\"},{\"club_id\":\"${APEX_CLUB_ID}\",\"user_id\":\"${ATHLETE_ID}\",\"role\":\"athlete\",\"status\":\"active\"},{\"club_id\":\"${OTHER_CLUB_ID}\",\"user_id\":\"${OTHER_ID}\",\"role\":\"athlete\",\"status\":\"active\"}]" >/dev/null

curl -fsS -X POST "${SUPABASE_URL}/rest/v1/group_memberships" \
  -H "apikey: $SERVICE_KEY" -H "Authorization: Bearer $SERVICE_KEY" \
  -H "Content-Type: application/json" \
  -d "[{\"club_id\":\"${APEX_CLUB_ID}\",\"group_id\":\"${APEX_GROUP_ID}\",\"user_id\":\"${ATHLETE_ID}\",\"group_role\":\"athlete\",\"assigned_tier\":\"foundations\"},{\"club_id\":\"${OTHER_CLUB_ID}\",\"group_id\":\"${OTHER_GROUP_ID}\",\"user_id\":\"${OTHER_ID}\",\"group_role\":\"athlete\",\"assigned_tier\":\"performance\"}]" >/dev/null

COACH_JWT="$(sign_in_jwt "$COACH_EMAIL")"
ATHLETE_JWT="$(sign_in_jwt "$ATHLETE_EMAIL")"
OTHER_JWT="$(sign_in_jwt "$OTHER_EMAIL")"

echo "==> [3/3] Running live M02 Coach Publish-to-Drift E2E smoke test"
SUPABASE_URL="$SUPABASE_URL" \
SUPABASE_PUBLISHABLE_KEY="$SUPABASE_PUBLISHABLE_KEY" \
SMOKE_COACH_JWT="$COACH_JWT" \
SMOKE_COACH_ID="$COACH_ID" \
SMOKE_ATHLETE_JWT="$ATHLETE_JWT" \
SMOKE_ATHLETE_ID="$ATHLETE_ID" \
SMOKE_OTHER_CLUB_JWT="$OTHER_JWT" \
SMOKE_OTHER_ATHLETE_ID="$OTHER_ID" \
dart test packages/modules/altis_programs/test/coach_publish_e2e_smoke_test.dart

echo "OK: M02 COACH-4 live Publish-to-Drift smoke test passed."
