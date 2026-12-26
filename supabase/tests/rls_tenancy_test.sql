-- pgTAP RLS Multi-Tenant Isolation & Role Enforcement Suite (M01 DATA-2)
begin;
select plan(6);

-- 1. Verify RLS is enabled on every core public table
select ok(
  (
    select bool_and(c.relrowsecurity)
    from pg_class c
    join pg_namespace n on n.oid = c.relnamespace
    where n.nspname = 'public'
      and c.relkind = 'r'
      and c.relname in (
        'clubs', 'club_memberships', 'training_groups', 'group_memberships',
        'club_invites', 'exercises', 'programs', 'program_assignments',
        'program_weeks', 'workout_templates', 'workout_blocks', 'block_items',
        'workout_sessions', 'set_logs', 'athlete_benchmarks'
      )
  ),
  'RLS must be enabled on all 15 public tables'
);

-- 2. Verify no policy references deprecated auth.role() or unsafe user_metadata
select is(
  (
    select count(*)::int
    from pg_policies
    where schemaname = 'public'
      and (
        coalesce(qual, '') ~* 'auth\.role\(|user_metadata'
        or coalesce(with_check, '') ~* 'auth\.role\(|user_metadata'
      )
  ),
  0,
  'Zero RLS policies may use deprecated auth.role() or untrusted user_metadata'
);

-- 3. Verify analytics view uses security_invoker = true
select ok(
  exists (
    select 1
    from pg_class c
    join pg_namespace n on n.oid = c.relnamespace
    where n.nspname = 'public'
      and c.relname = 'group_adherence_7d'
      and 'security_invoker=true' = any(coalesce(c.reloptions, '{}'))
  ),
  'group_adherence_7d view must enforce security_invoker = true'
);

-- 4. Seed two isolated clubs & athletes inside transaction to test cross-club isolation
insert into auth.users (id, email) values
  ('11111111-1111-7111-8111-111111111111', 'ath_a@club-a.test'),
  ('22222222-2222-7222-8222-222222222222', 'ath_b@club-b.test')
on conflict (id) do nothing;

insert into public.clubs (id, slug, name) values
  ('aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1', 'club-a-test', 'Club A'),
  ('bbbbbbb2-bbbb-7bbb-8bbb-bbbbbbbbbbb2', 'club-b-test', 'Club B');

insert into public.club_memberships (club_id, user_id, role) values
  ('aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1', '11111111-1111-7111-8111-111111111111', 'athlete'),
  ('bbbbbbb2-bbbb-7bbb-8bbb-bbbbbbbbbbb2', '22222222-2222-7222-8222-222222222222', 'athlete');

insert into public.training_groups (id, club_id, name) values
  ('aaaaaaa1-0000-7aaa-8aaa-000000000001', 'aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1', 'Group A'),
  ('bbbbbbb2-0000-7bbb-8bbb-000000000002', 'bbbbbbb2-bbbb-7bbb-8bbb-bbbbbbbbbbb2', 'Group B');

insert into public.group_memberships (club_id, group_id, user_id, group_role) values
  ('aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1', 'aaaaaaa1-0000-7aaa-8aaa-000000000001', '11111111-1111-7111-8111-111111111111', 'athlete'),
  ('bbbbbbb2-bbbb-7bbb-8bbb-bbbbbbbbbbb2', 'bbbbbbb2-0000-7bbb-8bbb-000000000002', '22222222-2222-7222-8222-222222222222', 'athlete');

insert into public.workout_sessions (id, club_id, group_id, athlete_id, scheduled_for) values
  ('aaaaaaa1-9999-7aaa-8aaa-000000000001', 'aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1', 'aaaaaaa1-0000-7aaa-8aaa-000000000001', '11111111-1111-7111-8111-111111111111', current_date),
  ('bbbbbbb2-9999-7bbb-8bbb-000000000002', 'bbbbbbb2-bbbb-7bbb-8bbb-bbbbbbbbbbb2', 'bbbbbbb2-0000-7bbb-8bbb-000000000002', '22222222-2222-7222-8222-222222222222', current_date);

-- Switch role to authenticated Athlete A
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"11111111-1111-7111-8111-111111111111","role":"authenticated"}', true);

-- 4. Athlete A sees only Club A
select is(
  (select count(*)::int from public.clubs where id in ('aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1', 'bbbbbbb2-bbbb-7bbb-8bbb-bbbbbbbbbbb2')),
  1,
  'Athlete A cannot read Club B'
);

-- 5. Athlete A sees zero sessions from Club B
select is(
  (select count(*)::int from public.workout_sessions where club_id = 'bbbbbbb2-bbbb-7bbb-8bbb-bbbbbbbbbbb2'),
  0,
  'Athlete A sees 0 workout_sessions from Club B'
);

-- 6. Athlete A cannot reassign own session to Club B (WITH CHECK violation)
select throws_ok(
  $$
    update public.workout_sessions
    set club_id = 'bbbbbbb2-bbbb-7bbb-8bbb-bbbbbbbbbbb2'
    where id = 'aaaaaaa1-9999-7aaa-8aaa-000000000001'
  $$,
  '42501',
  null,
  'Athlete A cannot reassign workout_session club_id to another club'
);

select * from finish();
rollback;
