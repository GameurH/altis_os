// Deno Edge Function: publish-program-week
// Privileged workflow: verifies caller JWT & active club_owner/head_coach membership
// (never trusts user_metadata), then delegates to the atomic SECURITY INVOKER RPC
// `public.publish_program_week` under the caller's JWT for row-locked optimistic
// concurrency (409), schema_v/non-medical validation (422), and watermark bumps.

import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
import {
  CORS_HEADERS,
  jsonResponse,
  mapPublishRpcError,
  parsePublishWeekBody,
} from '../_shared/publish_helpers.ts';

Deno.serve(async (req: Request): Promise<Response> => {
  if (req.method === 'OPTIONS') {
    return new Response(null, { status: 204, headers: CORS_HEADERS });
  }
  if (req.method !== 'POST') {
    return jsonResponse({ error: 'Method not allowed' }, 405);
  }

  const supabaseUrl = Deno.env.get('SUPABASE_URL');
  const serviceRoleKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
  const anonKey =
    Deno.env.get('SUPABASE_ANON_KEY') ?? Deno.env.get('SUPABASE_PUBLISHABLE_KEY');
  if (!supabaseUrl || !serviceRoleKey || !anonKey) {
    return jsonResponse({ error: 'Server configuration error' }, 500);
  }

  const authHeader = req.headers.get('authorization');
  if (!authHeader?.startsWith('Bearer ')) {
    return jsonResponse({ error: 'Missing bearer token' }, 401);
  }
  const jwt = authHeader.slice('Bearer '.length).trim();
  if (!jwt) {
    return jsonResponse({ error: 'Missing bearer token' }, 401);
  }

  const supabaseAdmin = createClient(supabaseUrl, serviceRoleKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });

  // Authenticate caller JWT before parsing request body.
  const { data: userData, error: userError } = await supabaseAdmin.auth.getUser(
    jwt,
  );
  if (userError || !userData.user) {
    return jsonResponse({ error: 'Invalid or expired auth token' }, 401);
  }
  const caller = userData.user;

  const rawBody = await req.json().catch(() => null);
  const parsed = parsePublishWeekBody(rawBody);
  if (!parsed.ok) {
    return jsonResponse({ error: parsed.error, code: parsed.code }, parsed.status);
  }
  const payload = parsed.value;

  const { data: membership, error: membershipError } = await supabaseAdmin
    .from('club_memberships')
    .select('role, status')
    .eq('club_id', payload.club_id)
    .eq('user_id', caller.id)
    .eq('status', 'active')
    .maybeSingle();

  if (membershipError) {
    return jsonResponse({ error: 'Failed to verify caller membership' }, 500);
  }
  if (
    !membership ||
    (membership.role !== 'club_owner' && membership.role !== 'head_coach')
  ) {
    return jsonResponse(
      {
        error: 'Only club_owner or head_coach may publish program weeks',
        code: 'FORBIDDEN',
      },
      403,
    );
  }

  // Execute the atomic SECURITY INVOKER RPC strictly under the caller's JWT.
  const supabaseUser = createClient(supabaseUrl, anonKey, {
    global: {
      headers: {
        Authorization: `Bearer ${jwt}`,
      },
    },
    auth: { persistSession: false, autoRefreshToken: false },
  });

  const { data, error } = await supabaseUser.rpc('publish_program_week', {
    p_club_id: payload.club_id,
    p_program_id: payload.program_id,
    p_program_week_id: payload.program_week_id,
    p_expected_version: payload.expected_version,
    p_group_ids: payload.group_ids,
    p_starts_on: payload.starts_on,
    p_ends_on: payload.ends_on,
    p_active_week_offset: payload.active_week_offset,
    p_acknowledge_non_medical: payload.acknowledge_non_medical,
  });

  if (error) {
    const mapped = mapPublishRpcError(error);
    return jsonResponse({ error: mapped.error, code: mapped.code }, mapped.status);
  }

  return jsonResponse(data as Record<string, unknown>, 200);
});
