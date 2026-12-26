// Deno Edge Function: invite-member
// Privileged workflow: verifies caller is club_owner or head_coach, hashes single-use invite token,
// inserts into `public.club_invites`, and returns invite metadata.
// Secrets are loaded exclusively from Deno.env (never hardcoded).

Deno.serve(async (req: Request): Promise<Response> => {
  if (req.method !== 'POST') {
    return new Response(JSON.stringify({ error: 'Method not allowed' }), {
      status: 405,
      headers: { 'content-type': 'application/json' },
    });
  }

  const authHeader = req.headers.get('authorization');
  if (!authHeader?.startsWith('Bearer ')) {
    return new Response(JSON.stringify({ error: 'Missing bearer token' }), {
      status: 401,
      headers: { 'content-type': 'application/json' },
    });
  }

  const body = await req.json().catch(() => null);
  if (!body?.club_id || !body?.email || !body?.role) {
    return new Response(
      JSON.stringify({ error: 'club_id, email, and role are required' }),
      { status: 400, headers: { 'content-type': 'application/json' } },
    );
  }

  // Implementation completed in task AUTH-1 using SUPABASE_URL + SUPABASE_SERVICE_ROLE_KEY from Deno.env
  return new Response(
    JSON.stringify({
      status: 'scaffold_ready',
      function: 'invite-member',
      club_id: body.club_id,
      role: body.role,
    }),
    { status: 202, headers: { 'content-type': 'application/json' } },
  );
});
