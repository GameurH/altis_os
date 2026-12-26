// Deno Edge Function: invite-member
// Privileged workflow: verifies caller is active club_owner or head_coach, hashes single-use
// invite token (SHA-256), inserts into `public.club_invites`, and returns invite metadata.
// Secrets are loaded exclusively from Deno.env (never hardcoded).
// Never reads or trusts `user_metadata` for authorization.

import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
import {
  CORS_HEADERS,
  generateInviteToken,
  isUuid,
  jsonResponse,
  normalizeEmail,
  parseExpiresInHours,
  sha256Hex,
  validateInvitePermission,
} from '../_shared/invite_helpers.ts';

Deno.serve(async (req: Request): Promise<Response> => {
  if (req.method === 'OPTIONS') {
    return new Response(null, { status: 204, headers: CORS_HEADERS });
  }
  if (req.method !== 'POST') {
    return jsonResponse({ error: 'Method not allowed' }, 405);
  }

  const supabaseUrl = Deno.env.get('SUPABASE_URL');
  const serviceRoleKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
  if (!supabaseUrl || !serviceRoleKey) {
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

  const body = await req.json().catch(() => null);
  if (!body || typeof body !== 'object') {
    return jsonResponse({ error: 'Invalid JSON body' }, 400);
  }

  const clubId = (body as Record<string, unknown>).club_id;
  const email = normalizeEmail((body as Record<string, unknown>).email);
  const rawRole = (body as Record<string, unknown>).role;
  const groupId = (body as Record<string, unknown>).group_id ?? null;
  const expiresInHours = parseExpiresInHours(
    (body as Record<string, unknown>).expires_in_hours,
  );

  if (!isUuid(clubId) || !email || rawRole === undefined) {
    return jsonResponse(
      { error: 'Valid club_id (UUID), email, and role are required' },
      400,
    );
  }
  if (groupId !== null && !isUuid(groupId)) {
    return jsonResponse({ error: 'group_id must be a valid UUID' }, 400);
  }
  if (expiresInHours === null) {
    return jsonResponse(
      { error: 'expires_in_hours must be an integer between 1 and 168' },
      400,
    );
  }

  const supabaseAdmin = createClient(supabaseUrl, serviceRoleKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });

  const { data: userData, error: userError } = await supabaseAdmin.auth.getUser(
    jwt,
  );
  if (userError || !userData.user) {
    return jsonResponse({ error: 'Invalid or expired auth token' }, 401);
  }
  const caller = userData.user;

  const { data: membership, error: membershipError } = await supabaseAdmin
    .from('club_memberships')
    .select('role, status')
    .eq('club_id', clubId)
    .eq('user_id', caller.id)
    .eq('status', 'active')
    .maybeSingle();

  if (membershipError) {
    return jsonResponse({ error: 'Failed to verify caller membership' }, 500);
  }
  if (!membership) {
    return jsonResponse({ error: 'Not an active member of this club' }, 403);
  }

  const permission = validateInvitePermission(membership.role, rawRole);
  if (!permission.ok) {
    return jsonResponse({ error: permission.error }, permission.status);
  }

  if (groupId !== null) {
    const { data: group, error: groupError } = await supabaseAdmin
      .from('training_groups')
      .select('id, is_archived')
      .eq('id', groupId)
      .eq('club_id', clubId)
      .maybeSingle();

    if (groupError) {
      return jsonResponse({ error: 'Failed to verify training group' }, 500);
    }
    if (!group || group.is_archived) {
      return jsonResponse(
        { error: 'Training group not found or archived in this club' },
        400,
      );
    }
  }

  const rawToken = generateInviteToken();
  const tokenHash = await sha256Hex(rawToken);
  const expiresAt = new Date(
    Date.now() + expiresInHours * 60 * 60 * 1000,
  ).toISOString();

  const { data: inserted, error: insertError } = await supabaseAdmin
    .from('club_invites')
    .insert({
      club_id: clubId,
      group_id: groupId,
      email,
      role: permission.role,
      token_hash: tokenHash,
      invited_by: caller.id,
      expires_at: expiresAt,
    })
    .select('id, club_id, group_id, email, role, expires_at')
    .single();

  if (insertError || !inserted) {
    return jsonResponse({ error: 'Failed to create club invite' }, 500);
  }

  return jsonResponse(
    {
      invite_id: inserted.id,
      club_id: inserted.club_id,
      group_id: inserted.group_id,
      email: inserted.email,
      role: inserted.role,
      invite_token: rawToken,
      expires_at: inserted.expires_at,
    },
    201,
  );
});
