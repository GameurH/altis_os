// Deno Edge Function: publish-program-week
// Privileged workflow: validates all polymorphic blocks & non-medical disclaimers,
// increments program version, flips status to `published`, and updates sync watermarks.

Deno.serve(async (req: Request): Promise<Response> => {
  if (req.method !== 'POST') {
    return new Response(JSON.stringify({ error: 'Method not allowed' }), {
      status: 405,
      headers: { 'content-type': 'application/json' },
    });
  }

  const body = await req.json().catch(() => null);
  if (!body?.program_id || !body?.club_id) {
    return new Response(
      JSON.stringify({ error: 'program_id and club_id are required' }),
      { status: 400, headers: { 'content-type': 'application/json' } },
    );
  }

  return new Response(
    JSON.stringify({
      status: 'scaffold_ready',
      function: 'publish-program-week',
      program_id: body.program_id,
    }),
    { status: 202, headers: { 'content-type': 'application/json' } },
  );
});
