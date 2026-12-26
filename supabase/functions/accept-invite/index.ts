// Deno Edge Function: accept-invite
// Privileged workflow: validates hashed single-use invite token, enforces expiry (410),
// replay protection (409), and email binding (403), atomically claims the invite row,
// and provisions `club_memberships` (+ optional `group_memberships`) with rollback on failure.
// Never reads or trusts `user_metadata` for authorization.

import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
import {
  CORS_HEADERS,
  jsonResponse,
  normalizeEmail,
  sha256Hex,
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
  const rawToken =
    body && typeof body === 'object'
      ? (body as Record<string, unknown>).invite_token
      : null;
  if (typeof rawToken !== 'string' || rawToken.trim().length === 0) {
    return jsonResponse({ error: 'invite_token is required' }, 400);
  }
  const inviteToken = rawToken.trim();

  const supabaseAdmin = createClient(supabaseUrl, serviceRoleKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });

  const { data: userData, error: userError } = await supabaseAdmin.auth.getUser(
    jwt,
  );
  if (userError || !userData.user) {
    return jsonResponse({ error: 'Invalid or expired auth token' }, 401);
  }
  const user = userData.user;
  const userEmail = normalizeEmail(user.email);
  if (!userEmail) {
    return jsonResponse(
      { error: 'Authenticated account must have a verified email' },
      403,
    );
  }

  const tokenHash = await sha256Hex(inviteToken);
  const { data: invite, error: lookupError } = await supabaseAdmin
    .from('club_invites')
    .select('id, club_id, group_id, email, role, expires_at, accepted_at')
    .eq('token_hash', tokenHash)
    .maybeSingle();

  if (lookupError) {
    return jsonResponse({ error: 'Failed to look up invite' }, 500);
  }
  if (!invite) {
    return jsonResponse(
      { error: 'Invite not found', code: 'INVITE_NOT_FOUND' },
      404,
    );
  }
  if (invite.accepted_at !== null) {
    return jsonResponse(
      { error: 'Invite has already been used', code: 'INVITE_ALREADY_USED' },
      409,
    );
  }

  const now = new Date();
  const nowIso = now.toISOString();
  if (new Date(invite.expires_at).getTime() <= now.getTime()) {
    return jsonResponse(
      { error: 'Invite has expired', code: 'INVITE_EXPIRED' },
      410,
    );
  }

  const inviteEmail = normalizeEmail(invite.email);
  if (!inviteEmail || inviteEmail !== userEmail) {
    return jsonResponse(
      {
        error: 'Invite email does not match authenticated user',
        code: 'INVITE_EMAIL_MISMATCH',
      },
      403,
    );
  }

  // Atomic single-use claim guarded by accepted_at IS NULL AND expires_at > now
  const { data: claimed, error: claimError } = await supabaseAdmin
    .from('club_invites')
    .update({ accepted_at: nowIso })
    .eq('id', invite.id)
    .is('accepted_at', null)
    .gt('expires_at', nowIso)
    .select('id, club_id, group_id, role')
    .maybeSingle();

  if (claimError) {
    return jsonResponse({ error: 'Failed to claim invite' }, 500);
  }
  if (!claimed) {
    const { data: current } = await supabaseAdmin
      .from('club_invites')
      .select('accepted_at, expires_at')
      .eq('id', invite.id)
      .maybeSingle();
    if (!current) {
      return jsonResponse(
        { error: 'Invite not found', code: 'INVITE_NOT_FOUND' },
        404,
      );
    }
    if (current.accepted_at !== null) {
      return jsonResponse(
        { error: 'Invite has already been used', code: 'INVITE_ALREADY_USED' },
        409,
      );
    }
    return jsonResponse(
      { error: 'Invite has expired', code: 'INVITE_EXPIRED' },
      410,
    );
  }

  const releaseClaim = async (): Promise<void> => {
    await supabaseAdmin
      .from('club_invites')
      .update({ accepted_at: null })
      .eq('id', claimed.id);
  };

  const { data: existingMembership, error: memberLookupError } =
    await supabaseAdmin
      .from('club_memberships')
      .select('id, role, status')
      .eq('club_id', claimed.club_id)
      .eq('user_id', user.id)
      .maybeSingle();

  if (memberLookupError) {
    await releaseClaim();
    return jsonResponse({ error: 'Failed to check club membership' }, 500);
  }

  let createdMembershipId: string | null = null;
  let effectiveRole: string;

  if (existingMembership) {
    if (existingMembership.status === 'suspended') {
      await releaseClaim();
      return jsonResponse(
        {
          error: 'Membership is suspended in this club',
          code: 'MEMBERSHIP_SUSPENDED',
        },
        403,
      );
    }
    // Preserve existing active role to avoid silent privilege downgrades
    effectiveRole = existingMembership.role;
  } else {
    const { data: newMembership, error: memberInsertError } =
      await supabaseAdmin
        .from('club_memberships')
        .insert({
          club_id: claimed.club_id,
          user_id: user.id,
          role: claimed.role,
          status: 'active',
        })
        .select('id, role')
        .single();

    if (memberInsertError || !newMembership) {
      await releaseClaim();
      return jsonResponse({ error: 'Failed to create club membership' }, 500);
    }
    createdMembershipId = newMembership.id;
    effectiveRole = newMembership.role;
  }

  let groupRole: string | null = null;
  let assignedTier: string | null = null;

  if (claimed.group_id !== null) {
    groupRole = claimed.role === 'athlete' ? 'athlete' : 'coach';
    assignedTier = 'performance';
    const { error: groupUpsertError } = await supabaseAdmin
      .from('group_memberships')
      .upsert(
        {
          club_id: claimed.club_id,
          group_id: claimed.group_id,
          user_id: user.id,
          group_role: groupRole,
          assigned_tier: assignedTier,
        },
        { onConflict: 'group_id,user_id' },
      );

    if (groupUpsertError) {
      if (createdMembershipId !== null) {
        await supabaseAdmin
          .from('club_memberships')
          .delete()
          .eq('id', createdMembershipId);
      }
      await releaseClaim();
      return jsonResponse({ error: 'Failed to create group membership' }, 500);
    }
  }

  return jsonResponse(
    {
      club_id: claimed.club_id,
      role: effectiveRole,
      group_id: claimed.group_id,
      group_role: groupRole,
      assigned_tier: assignedTier,
    },
    200,
  );
});
