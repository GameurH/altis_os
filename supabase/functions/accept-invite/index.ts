// Deno Edge Function: accept-invite
// Privileged workflow: validates hashed invite token, checks expiry, and atomically creates
// `club_memberships` (+ optional `group_memberships`) for the authenticated user.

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
  if (!body?.invite_token) {
    return new Response(JSON.stringify({ error: 'invite_token is required' }), {
      status: 400,
      headers: { 'content-type': 'application/json' },
    });
  }

  return new Response(
    JSON.stringify({ status: 'scaffold_ready', function: 'accept-invite' }),
    { status: 202, headers: { 'content-type': 'application/json' } },
  );
});
