-- pgTAP RLS Multi-Tenant Isolation, Role Matrix & Sync Idempotency Suite (M01 DATA-1 / DATA-2)
begin;
select plan(53);

-- ---------------------------------------------------------------------------
-- A. Structural Security & Advisors Invariants (Tests 1..7)
-- ---------------------------------------------------------------------------

-- 1. RLS enabled on all 15 public tables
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
  '1. RLS must be enabled on all 15 public tables'
);

-- 2. Zero policies reference deprecated auth.role() or unsafe user_metadata
select is(
  (
    select count(*)::int
    from pg_policies
    where schemaname in ('public', 'storage')
      and (
        coalesce(qual, '') ~* 'auth\.role\(|user_metadata'
        or coalesce(with_check, '') ~* 'auth\.role\(|user_metadata'
      )
  ),
  0,
  '2. Zero policies in public/storage may use auth.role() or user_metadata'
);

-- 3. Zero duplicate permissive RLS policies in public & club_media_* storage policies
select is(
  (
    select count(*)::int
    from (
      select schemaname, tablename, roles, cmd
      from pg_policies
      where (schemaname = 'public' or (schemaname = 'storage' and policyname like 'club_media_%'))
        and permissive = 'PERMISSIVE'
      group by schemaname, tablename, roles, cmd
      having count(*) > 1
    ) dup
  ),
  0,
  '3. Zero multiple permissive policies per table, role, and command'
);

-- 4. Every UPDATE policy in public defines both USING and WITH CHECK
select is(
  (
    select count(*)::int
    from pg_policies
    where schemaname = 'public'
      and cmd = 'UPDATE'
      and (qual is null or with_check is null)
  ),
  0,
  '4. Every UPDATE policy in public must include both USING and WITH CHECK'
);

-- 5. Zero unindexed foreign key constraints in public (non-partial leading-column indexes)
select is(
  (
    select count(*)::int
    from pg_constraint c
    join pg_class r on r.oid = c.conrelid
    join pg_namespace n on n.oid = r.relnamespace
    where n.nspname = 'public'
      and c.contype = 'f'
      and not exists (
        select 1
        from pg_index i
        where i.indrelid = c.conrelid
          and i.indisvalid
          and i.indpred is null
          and ((string_to_array(i.indkey::text, ' '))::smallint[])[1:array_length(c.conkey, 1)] = c.conkey
      )
  ),
  0,
  '5. Zero unindexed foreign key constraints in public schema'
);

-- 6. group_adherence_7d view uses security_invoker = true
select ok(
  exists (
    select 1
    from pg_class c
    join pg_namespace n on n.oid = c.relnamespace
    where n.nspname = 'public'
      and c.relname = 'group_adherence_7d'
      and 'security_invoker=true' = any(coalesce(c.reloptions, '{}'))
  ),
  '6. group_adherence_7d view must enforce security_invoker = true'
);

-- 7. public.sync_push_batch runs as SECURITY INVOKER (prosecdef = false)
select ok(
  exists (
    select 1
    from pg_proc p
    join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public'
      and p.proname = 'sync_push_batch'
      and p.prosecdef = false
  ),
  '7. public.sync_push_batch must remain SECURITY INVOKER'
);

-- ---------------------------------------------------------------------------
-- B. Seed 2 Clubs x 4 Roles + Suspended User + Demoted Coach + Program Hierarchy
-- ---------------------------------------------------------------------------
insert into auth.users (id, email) values
  ('00000001-0000-7000-8000-000000000001', 'owner_a@club-a.test'),
  ('00000001-0000-7000-8000-000000000002', 'head_a@club-a.test'),
  ('00000001-0000-7000-8000-000000000003', 'gcoach_a@club-a.test'),
  ('11111111-1111-7111-8111-111111111111', 'ath_a1@club-a.test'),
  ('11111111-1111-7111-8111-111111111112', 'ath_a2@club-a.test'),
  ('00000001-0000-7000-8000-000000000008', 'demoted_a@club-a.test'),
  ('00000001-0000-7000-8000-000000000009', 'susp_a@club-a.test'),
  ('22222222-2222-7222-8222-222222222222', 'ath_b1@club-b.test'),
  ('99999999-9999-7999-8999-999999999999', 'non_member@outsider.test')
on conflict (id) do nothing;

insert into public.clubs (id, slug, name) values
  ('aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1', 'club-a-test', 'Club A'),
  ('bbbbbbb2-bbbb-7bbb-8bbb-bbbbbbbbbbb2', 'club-b-test', 'Club B');

insert into public.club_memberships (club_id, user_id, role, status) values
  ('aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1', '00000001-0000-7000-8000-000000000001', 'club_owner', 'active'),
  ('aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1', '00000001-0000-7000-8000-000000000002', 'head_coach', 'active'),
  ('aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1', '00000001-0000-7000-8000-000000000003', 'group_coach', 'active'),
  ('aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1', '11111111-1111-7111-8111-111111111111', 'athlete', 'active'),
  ('aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1', '11111111-1111-7111-8111-111111111112', 'athlete', 'active'),
  ('aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1', '00000001-0000-7000-8000-000000000008', 'athlete', 'active'),
  ('aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1', '00000001-0000-7000-8000-000000000009', 'group_coach', 'suspended'),
  ('bbbbbbb2-bbbb-7bbb-8bbb-bbbbbbbbbbb2', '22222222-2222-7222-8222-222222222222', 'athlete', 'active');

insert into public.training_groups (id, club_id, name) values
  ('aaaaaaa1-0000-7aaa-8aaa-000000000001', 'aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1', 'Group A1'),
  ('aaaaaaa1-0000-7aaa-8aaa-000000000002', 'aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1', 'Group A2'),
  ('bbbbbbb2-0000-7bbb-8bbb-000000000001', 'bbbbbbb2-bbbb-7bbb-8bbb-bbbbbbbbbbb2', 'Group B1');

insert into public.group_memberships (club_id, group_id, user_id, group_role) values
  ('aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1', 'aaaaaaa1-0000-7aaa-8aaa-000000000001', '00000001-0000-7000-8000-000000000003', 'coach'),
  ('aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1', 'aaaaaaa1-0000-7aaa-8aaa-000000000001', '11111111-1111-7111-8111-111111111111', 'athlete'),
  ('aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1', 'aaaaaaa1-0000-7aaa-8aaa-000000000002', '11111111-1111-7111-8111-111111111112', 'athlete'),
  -- Stale group_role='coach' on an active athlete (simulates demoted coach)
  ('aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1', 'aaaaaaa1-0000-7aaa-8aaa-000000000001', '00000001-0000-7000-8000-000000000008', 'coach'),
  ('aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1', 'aaaaaaa1-0000-7aaa-8aaa-000000000001', '00000001-0000-7000-8000-000000000009', 'coach'),
  ('bbbbbbb2-bbbb-7bbb-8bbb-bbbbbbbbbbb2', 'bbbbbbb2-0000-7bbb-8bbb-000000000001', '22222222-2222-7222-8222-222222222222', 'athlete');

insert into public.club_invites (club_id, group_id, email, role, token_hash, invited_by, expires_at) values
  ('aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1', 'aaaaaaa1-0000-7aaa-8aaa-000000000001', 'new@club-a.test', 'athlete', 'hash-a1', '00000001-0000-7000-8000-000000000001', now() + interval '7 days');

insert into public.exercises (id, club_id, name, movement_pattern) values
  ('eeeeeee0-0000-7000-8000-000000000001', null, 'Global Test Squat', 'knee_dominant'),
  ('eeeeeee1-0000-7000-8000-000000000001', 'aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1', 'Club A Private Drill', 'skill'),
  ('eeeeeeeb-0000-7000-8000-000000000001', 'bbbbbbb2-bbbb-7bbb-8bbb-bbbbbbbbbbb2', 'Club B Private Drill', 'skill');

insert into public.programs (id, club_id, category, title, status) values
  ('aaaaaaa1-1000-7aaa-8aaa-000000000001', 'aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1', 'strength_hypertrophy', 'Prog A1 Published', 'published'),
  ('aaaaaaa1-1000-7aaa-8aaa-000000000002', 'aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1', 'conditioning_hiit', 'Prog A2 Published', 'published'),
  ('aaaaaaa1-1000-7aaa-8aaa-000000000003', 'aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1', 'sport_skill', 'Prog A Draft', 'draft');

insert into public.program_assignments (club_id, program_id, group_id, starts_on) values
  ('aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1', 'aaaaaaa1-1000-7aaa-8aaa-000000000001', 'aaaaaaa1-0000-7aaa-8aaa-000000000001', current_date),
  ('aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1', 'aaaaaaa1-1000-7aaa-8aaa-000000000002', 'aaaaaaa1-0000-7aaa-8aaa-000000000002', current_date);

insert into public.program_weeks (id, club_id, program_id, week_number) values
  ('aaaaaaa1-2000-7aaa-8aaa-000000000001', 'aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1', 'aaaaaaa1-1000-7aaa-8aaa-000000000001', 1),
  ('aaaaaaa1-2000-7aaa-8aaa-000000000002', 'aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1', 'aaaaaaa1-1000-7aaa-8aaa-000000000002', 1),
  ('aaaaaaa1-2000-7aaa-8aaa-000000000003', 'aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1', 'aaaaaaa1-1000-7aaa-8aaa-000000000003', 1);

insert into public.workout_templates (id, club_id, program_week_id, day_of_week, title) values
  ('aaaaaaa1-3000-7aaa-8aaa-000000000001', 'aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1', 'aaaaaaa1-2000-7aaa-8aaa-000000000001', 1, 'WT A1 Published'),
  ('aaaaaaa1-3000-7aaa-8aaa-000000000002', 'aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1', 'aaaaaaa1-2000-7aaa-8aaa-000000000002', 1, 'WT A2 Published'),
  ('aaaaaaa1-3000-7aaa-8aaa-000000000003', 'aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1', 'aaaaaaa1-2000-7aaa-8aaa-000000000003', 1, 'WT A Draft');

insert into public.workout_blocks (id, club_id, workout_template_id, position, block_type, title) values
  ('aaaaaaa1-4000-7aaa-8aaa-000000000001', 'aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1', 'aaaaaaa1-3000-7aaa-8aaa-000000000001', 0, 'straight_sets', 'Block A1'),
  ('aaaaaaa1-4000-7aaa-8aaa-000000000002', 'aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1', 'aaaaaaa1-3000-7aaa-8aaa-000000000002', 0, 'emom', 'Block A2'),
  ('aaaaaaa1-4000-7aaa-8aaa-000000000003', 'aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1', 'aaaaaaa1-3000-7aaa-8aaa-000000000003', 0, 'skill_drill', 'Block Draft');

insert into public.block_items (id, club_id, workout_block_id, exercise_id, position, prescription_type, prescription) values
  ('aaaaaaa1-5000-7aaa-8aaa-000000000001', 'aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1', 'aaaaaaa1-4000-7aaa-8aaa-000000000001', 'eeeeeee0-0000-7000-8000-000000000001', 0, 'pct_1rm', '{"schema_v":1,"sets":4,"reps_min":5,"reps_max":5,"pct_1rm":0.8}'::jsonb),
  ('aaaaaaa1-5000-7aaa-8aaa-000000000002', 'aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1', 'aaaaaaa1-4000-7aaa-8aaa-000000000002', 'eeeeeee0-0000-7000-8000-000000000001', 0, 'time_interval', '{"schema_v":1,"rounds":10,"work_sec":45,"rest_sec":15}'::jsonb),
  ('aaaaaaa1-5000-7aaa-8aaa-000000000003', 'aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1', 'aaaaaaa1-4000-7aaa-8aaa-000000000003', 'eeeeeee1-0000-7000-8000-000000000001', 0, 'drill_quality', '{"schema_v":1,"sets":3,"attempts_per_set":3,"focus_cue":"Fast"}'::jsonb);

insert into public.workout_sessions (id, club_id, group_id, athlete_id, workout_template_id, scheduled_for, status) values
  ('aaaaaaa1-9999-7aaa-8aaa-000000000001', 'aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1', 'aaaaaaa1-0000-7aaa-8aaa-000000000001', '11111111-1111-7111-8111-111111111111', 'aaaaaaa1-3000-7aaa-8aaa-000000000001', current_date, 'in_progress'),
  ('aaaaaaa1-9999-7aaa-8aaa-000000000002', 'aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1', 'aaaaaaa1-0000-7aaa-8aaa-000000000002', '11111111-1111-7111-8111-111111111112', 'aaaaaaa1-3000-7aaa-8aaa-000000000002', current_date, 'in_progress'),
  ('bbbbbbb2-9999-7bbb-8bbb-000000000001', 'bbbbbbb2-bbbb-7bbb-8bbb-bbbbbbbbbbb2', 'bbbbbbb2-0000-7bbb-8bbb-000000000001', '22222222-2222-7222-8222-222222222222', null, current_date, 'in_progress');

-- ---------------------------------------------------------------------------
-- C. Domain & Cross-Club Integrity Constraints (Tests 8..14)
-- ---------------------------------------------------------------------------

-- 8. mobility_recovery requires non-medical acknowledgement
select throws_ok(
  $$
    insert into public.programs (club_id, category, title, requires_non_medical_ack)
    values ('aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1', 'mobility_recovery', 'Unsafe Recovery', false)
  $$,
  '23514',
  null,
  '8. mobility_recovery program without requires_non_medical_ack is rejected'
);

-- 9. Composite FK blocks cross-club group_memberships
select throws_ok(
  $$
    insert into public.group_memberships (club_id, group_id, user_id, group_role)
    values ('aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1', 'bbbbbbb2-0000-7bbb-8bbb-000000000001', '11111111-1111-7111-8111-111111111111', 'athlete')
  $$,
  '23503',
  null,
  '9. Composite FK blocks cross-club group_memberships injection'
);

-- 10. Composite FK blocks non-club-member group_memberships
select throws_ok(
  $$
    insert into public.group_memberships (club_id, group_id, user_id, group_role)
    values ('aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1', 'aaaaaaa1-0000-7aaa-8aaa-000000000001', '99999999-9999-7999-8999-999999999999', 'athlete')
  $$,
  '23503',
  null,
  '10. Composite FK blocks non-club-member from joining a training group'
);

-- 11. Exercise scope trigger blocks block_items cross-club exercise
select throws_ok(
  $$
    insert into public.block_items (club_id, workout_block_id, exercise_id, position, prescription_type, prescription)
    values ('aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1', 'aaaaaaa1-4000-7aaa-8aaa-000000000001', 'eeeeeeeb-0000-7000-8000-000000000001', 1, 'load_reps', '{"schema_v":1,"sets":3,"reps_min":8,"reps_max":10}'::jsonb)
  $$,
  '42501',
  null,
  '11. Exercise scope trigger blocks block_items referencing Club B private exercise'
);

-- 12. Exercise scope trigger blocks set_logs cross-club exercise
select throws_ok(
  $$
    insert into public.set_logs (id, club_id, workout_session_id, exercise_id, set_index, result_type, metrics, idempotency_key)
    values ('aaaaaaa1-8888-7aaa-8aaa-000000000098', 'aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1', 'aaaaaaa1-9999-7aaa-8aaa-000000000001', 'eeeeeeeb-0000-7000-8000-000000000001', 1, 'strength_set', '{"schema_v":1,"reps":5,"load":100,"unit":"kg"}'::jsonb, 'bad-ex-set')
  $$,
  '42501',
  null,
  '12. Exercise scope trigger blocks set_logs referencing Club B private exercise'
);

-- 13. Exercise scope trigger blocks athlete_benchmarks cross-club exercise
select throws_ok(
  $$
    insert into public.athlete_benchmarks (club_id, athlete_id, exercise_id, metric_key, value, unit)
    values ('aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1', '11111111-1111-7111-8111-111111111111', 'eeeeeeeb-0000-7000-8000-000000000001', '1rm', 100.0, 'kg')
  $$,
  '42501',
  null,
  '13. Exercise scope trigger blocks athlete_benchmarks referencing Club B private exercise'
);

-- 14. Exercise reassignment trigger blocks moving referenced Club A exercise to Club B
select throws_ok(
  $$
    update public.exercises
    set club_id = 'bbbbbbb2-bbbb-7bbb-8bbb-bbbbbbbbbbb2'
    where id = 'eeeeeee1-0000-7000-8000-000000000001'
  $$,
  '42501',
  null,
  '14. Reassignment trigger blocks moving referenced Club A exercise to Club B'
);

-- ---------------------------------------------------------------------------
-- D. Athlete A1 (Club A, Group A1) Isolation & Sync Idempotency (Tests 15..30)
-- ---------------------------------------------------------------------------
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"11111111-1111-7111-8111-111111111111","role":"authenticated"}', true);

-- 15. Sees only Club A
select is(
  (select count(*)::int from public.clubs),
  1,
  '15. Athlete A1 sees only Club A'
);

-- 16. Sees only Group A1 published program (0 draft, 0 Group A2)
select is(
  (select array_agg(id) from public.programs),
  array['aaaaaaa1-1000-7aaa-8aaa-000000000001'::uuid],
  '16. Athlete A1 sees only Group A1 published program'
);

-- 17. Sees only Group A1 program_weeks
select is(
  (select array_agg(id) from public.program_weeks),
  array['aaaaaaa1-2000-7aaa-8aaa-000000000001'::uuid],
  '17. Athlete A1 sees only Group A1 program_weeks'
);

-- 18. Sees only Group A1 workout_templates
select is(
  (select array_agg(id) from public.workout_templates),
  array['aaaaaaa1-3000-7aaa-8aaa-000000000001'::uuid],
  '18. Athlete A1 sees only Group A1 workout_templates'
);

-- 19. Sees only Group A1 workout_blocks
select is(
  (select array_agg(id) from public.workout_blocks),
  array['aaaaaaa1-4000-7aaa-8aaa-000000000001'::uuid],
  '19. Athlete A1 sees only Group A1 workout_blocks'
);

-- 20. Sees only Group A1 block_items
select is(
  (select array_agg(id) from public.block_items),
  array['aaaaaaa1-5000-7aaa-8aaa-000000000001'::uuid],
  '20. Athlete A1 sees only Group A1 block_items'
);

-- 21. Sees only own workout_sessions
select is(
  (select array_agg(id) from public.workout_sessions),
  array['aaaaaaa1-9999-7aaa-8aaa-000000000001'::uuid],
  '21. Athlete A1 sees only own workout_sessions'
);

-- 22. Sees only own group_adherence_7d row
select is(
  (select count(*)::int from public.group_adherence_7d),
  1,
  '22. Athlete A1 sees only own row in security_invoker group_adherence_7d'
);

-- 23. Cannot reassign own session club_id to Club B
select throws_ok(
  $$
    update public.workout_sessions
    set club_id = 'bbbbbbb2-bbbb-7bbb-8bbb-bbbbbbbbbbb2'
    where id = 'aaaaaaa1-9999-7aaa-8aaa-000000000001'
  $$,
  '42501',
  null,
  '23. Athlete A1 cannot reassign workout_session club_id to Club B'
);

-- 24. Cannot reassign own session group_id to Group A2 (not a member)
select throws_ok(
  $$
    update public.workout_sessions
    set group_id = 'aaaaaaa1-0000-7aaa-8aaa-000000000002'
    where id = 'aaaaaaa1-9999-7aaa-8aaa-000000000001'
  $$,
  '42501',
  null,
  '24. Athlete A1 cannot reassign workout_session group_id to unjoined group'
);

-- 25. sync_push_batch inserts workout_session (completed), set_log & athlete_benchmark
select is(
  (
    select jsonb_array_length(
      (public.sync_push_batch(jsonb_build_array(
        jsonb_build_object(
          'entity_type', 'workout_session',
          'idempotency_key', 'ws-s10',
          'client_updated_at', (now() - interval '60 minutes')::text,
          'payload', jsonb_build_object(
            'id', 'aaaaaaa1-9999-7aaa-8aaa-000000000010',
            'club_id', 'aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1',
            'group_id', 'aaaaaaa1-0000-7aaa-8aaa-000000000001',
            'workout_template_id', 'aaaaaaa1-3000-7aaa-8aaa-000000000001',
            'scheduled_for', current_date::text,
            'status', 'completed',
            'completed_at', (now() - interval '60 minutes')::text,
            'athlete_notes', 'Keep me'
          )
        ),
        jsonb_build_object(
          'entity_type', 'set_log',
          'idempotency_key', 's10:i1:1',
          'client_updated_at', (now() - interval '60 minutes')::text,
          'payload', jsonb_build_object(
            'id', 'aaaaaaa1-8888-7aaa-8aaa-000000000001',
            'club_id', 'aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1',
            'workout_session_id', 'aaaaaaa1-9999-7aaa-8aaa-000000000010',
            'workout_block_id', 'aaaaaaa1-4000-7aaa-8aaa-000000000001',
            'block_item_id', 'aaaaaaa1-5000-7aaa-8aaa-000000000001',
            'exercise_id', 'eeeeeee0-0000-7000-8000-000000000001',
            'set_index', 1,
            'result_type', 'strength_set',
            'metrics', jsonb_build_object('schema_v', 1, 'reps', 5, 'load', 112.5, 'unit', 'kg')
          )
        ),
        jsonb_build_object(
          'entity_type', 'athlete_benchmark',
          'idempotency_key', 'bm-s10-1rm',
          'client_updated_at', (now() - interval '60 minutes')::text,
          'payload', jsonb_build_object(
            'id', 'aaaaaaa1-7777-7aaa-8aaa-000000000001',
            'club_id', 'aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1',
            'exercise_id', 'eeeeeee0-0000-7000-8000-000000000001',
            'metric_key', '1rm',
            'value', 140.0,
            'unit', 'kg',
            'measured_at', (now() - interval '60 minutes')::text,
            'source_session_id', 'aaaaaaa1-9999-7aaa-8aaa-000000000010'
          )
        )
      )))->'acked_keys'
    )
  ),
  3,
  '25. sync_push_batch inserts workout_session, set_log & athlete_benchmark with 3 acks'
);

-- 26. Replay preserves 1 set_log, monotonic completed status, notes on partial update & original completed_at
select public.sync_push_batch(jsonb_build_array(
  jsonb_build_object(
    'entity_type', 'workout_session',
    'idempotency_key', 'ws-s10-replay',
    'client_updated_at', (now() - interval '10 minutes')::text,
    'payload', jsonb_build_object(
      'id', 'aaaaaaa1-9999-7aaa-8aaa-000000000010',
      'club_id', 'aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1',
      'group_id', 'aaaaaaa1-0000-7aaa-8aaa-000000000001',
      'scheduled_for', current_date::text,
      'status', 'in_progress',
      'completed_at', (now() - interval '10 minutes')::text
    )
  ),
  jsonb_build_object(
    'entity_type', 'set_log',
    'idempotency_key', 's10:i1:1',
    'client_updated_at', (now() - interval '10 minutes')::text,
    'payload', jsonb_build_object(
      'id', 'aaaaaaa1-8888-7aaa-8aaa-000000000099',
      'club_id', 'aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1',
      'workout_session_id', 'aaaaaaa1-9999-7aaa-8aaa-000000000010',
      'exercise_id', 'eeeeeee0-0000-7000-8000-000000000001',
      'set_index', 1,
      'result_type', 'strength_set',
      'metrics', jsonb_build_object('schema_v', 1, 'reps', 5, 'load', 115.0, 'unit', 'kg')
    )
  )
));

select is(
  (
    select concat_ws('|',
      (select count(*)::text from public.set_logs where idempotency_key = 's10:i1:1'),
      (select status from public.workout_sessions where id = 'aaaaaaa1-9999-7aaa-8aaa-000000000010'),
      (select athlete_notes from public.workout_sessions where id = 'aaaaaaa1-9999-7aaa-8aaa-000000000010'),
      (select (completed_at < now() - interval '30 minutes')::text from public.workout_sessions where id = 'aaaaaaa1-9999-7aaa-8aaa-000000000010')
    )
  ),
  '1|completed|Keep me|true',
  '26. Replay preserves 1 set_log, monotonic status, athlete_notes & original completed_at'
);

-- 27. Athlete A1 cannot hijack Athlete A2's same-club session as benchmark source_session_id
select throws_ok(
  $$
    insert into public.athlete_benchmarks (club_id, athlete_id, exercise_id, metric_key, value, unit, source_session_id)
    values ('aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1', '11111111-1111-7111-8111-111111111111', 'eeeeeee0-0000-7000-8000-000000000001', '1rm', 150.0, 'kg', 'aaaaaaa1-9999-7aaa-8aaa-000000000002')
  $$,
  '42501',
  null,
  '27. Athlete A1 cannot link Athlete A2 session as benchmark source_session_id'
);

-- 28. sync_push_batch(NULL) rejected cleanly
select throws_ok(
  $$ select public.sync_push_batch(null); $$,
  'P0001',
  'p_operations must be a JSON array',
  '28. sync_push_batch(NULL) raises validation error'
);

-- 29. sync_push_batch missing payload rejected cleanly
select throws_ok(
  $$
    select public.sync_push_batch(jsonb_build_array(
      jsonb_build_object(
        'entity_type', 'workout_session',
        'idempotency_key', 'missing-payload',
        'client_updated_at', now()::text
      )
    ));
  $$,
  'P0001',
  'payload must be a JSON object',
  '29. sync_push_batch rejects missing payload object'
);

-- 30. sync_push_batch rejects far-future client_updated_at clock spoofing
select throws_ok(
  $$
    select public.sync_push_batch(jsonb_build_array(
      jsonb_build_object(
        'entity_type', 'workout_session',
        'idempotency_key', 'future-ts',
        'client_updated_at', (now() + interval '1 hour')::text,
        'payload', '{}'::jsonb
      )
    ));
  $$,
  'P0001',
  'client_updated_at cannot be more than 5 minutes in the future',
  '30. sync_push_batch rejects future client_updated_at > 5 minutes'
);

-- ---------------------------------------------------------------------------
-- E. Athlete B1 (Club B) Cross-Club Attack Resistance (Tests 31..32)
-- ---------------------------------------------------------------------------
reset role;
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"22222222-2222-7222-8222-222222222222","role":"authenticated"}', true);

-- 31. Athlete B1 cannot overwrite Athlete A1's workout_session via sync_push_batch
select throws_ok(
  $$
    select public.sync_push_batch(jsonb_build_array(
      jsonb_build_object(
        'entity_type', 'workout_session',
        'idempotency_key', 'attack-b1',
        'client_updated_at', (now() - interval '5 minutes')::text,
        'payload', jsonb_build_object(
          'id', 'aaaaaaa1-9999-7aaa-8aaa-000000000001',
          'club_id', 'bbbbbbb2-bbbb-7bbb-8bbb-bbbbbbbbbbb2',
          'group_id', 'bbbbbbb2-0000-7bbb-8bbb-000000000001',
          'scheduled_for', current_date::text,
          'status', 'abandoned'
        )
      )
    ))
  $$,
  '42501',
  null,
  '31. Athlete B1 cannot overwrite Athlete A1 session via sync_push_batch'
);

-- 32. Storage helper denies Athlete B1 access to Club A path
select is(
  private.storage_club_role('aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1/exercises/demo.mp4'),
  null,
  '32. storage_club_role returns NULL for Athlete B1 on Club A media path'
);

-- ---------------------------------------------------------------------------
-- F. Group Coach A (Group A1 Only) Scoping & Escalation Guard (Tests 33..36)
-- ---------------------------------------------------------------------------
reset role;
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000001-0000-7000-8000-000000000003","role":"authenticated"}', true);

-- 33. Sees only Athlete A1 sessions & adherence (0 for A2 / B1)
select is(
  concat_ws('|',
    (select count(distinct athlete_id)::text from public.workout_sessions),
    (select count(*)::text from public.workout_sessions where athlete_id in ('11111111-1111-7111-8111-111111111112', '22222222-2222-7222-8222-222222222222')),
    (select count(*)::text from public.group_adherence_7d)
  ),
  '1|0|1',
  '33. Group Coach A reads only assigned Group A1 athletes and adherence'
);

-- 34. Can update Club A draft workout_template
update public.workout_templates
set title = 'WT A Draft Updated'
where id = 'aaaaaaa1-3000-7aaa-8aaa-000000000003';

select is(
  (select title from public.workout_templates where id = 'aaaaaaa1-3000-7aaa-8aaa-000000000003'),
  'WT A Draft Updated',
  '34. Group Coach A can edit Club A draft workout_template'
);

-- 35. Cannot update Group A2 published workout_template (0 rows updated)
update public.workout_templates
set title = 'WT A2 Hijacked'
where id = 'aaaaaaa1-3000-7aaa-8aaa-000000000002';

select is(
  (select title from public.workout_templates where id = 'aaaaaaa1-3000-7aaa-8aaa-000000000002'),
  'WT A2 Published',
  '35. Group Coach A cannot edit unassigned Group A2 published workout_template'
);

-- 36. Cannot escalate Athlete A1 to group_role = coach
select throws_ok(
  $$
    update public.group_memberships
    set group_role = 'coach'
    where group_id = 'aaaaaaa1-0000-7aaa-8aaa-000000000001'
      and user_id = '11111111-1111-7111-8111-111111111111'
  $$,
  '42501',
  null,
  '36. Group Coach A cannot escalate athlete to group_role = coach'
);

-- ---------------------------------------------------------------------------
-- G. Head Coach A (Club-Wide Programming, No Club Settings Update) (Tests 37..39)
-- ---------------------------------------------------------------------------
reset role;
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000001-0000-7000-8000-000000000002","role":"authenticated"}', true);

-- 37. Reads both Athlete A1 and Athlete A2 sessions (0 Club B)
select is(
  concat_ws('|',
    (select count(distinct athlete_id)::text from public.workout_sessions),
    (select count(*)::text from public.workout_sessions where club_id = 'bbbbbbb2-bbbb-7bbb-8bbb-bbbbbbbbbbb2')
  ),
  '2|0',
  '37. Head Coach A reads both Club A groups and 0 Club B sessions'
);

-- 38. Can create a new training_group in Club A
select lives_ok(
  $$
    insert into public.training_groups (club_id, name, discipline_tag)
    values ('aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1', 'Group A3 Conditioning', 'conditioning_hiit')
  $$,
  '38. Head Coach A can create a training group in Club A'
);

-- 39. Cannot update Club A settings row (club_owner only)
update public.clubs
set name = 'Club A Unauthorized'
where id = 'aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1';

select is(
  (select name from public.clubs where id = 'aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1'),
  'Club A',
  '39. Head Coach A cannot update club metadata row'
);

-- ---------------------------------------------------------------------------
-- H. Club Owner A & Safe Storage Helper (Tests 40..42)
-- ---------------------------------------------------------------------------
reset role;
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000001-0000-7000-8000-000000000001","role":"authenticated"}', true);

update public.clubs
set name = 'Club A Renamed'
where id = 'aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1';

update public.clubs
set name = 'Club B Hijacked'
where id = 'bbbbbbb2-bbbb-7bbb-8bbb-bbbbbbbbbbb2';

-- 40. Owner A sees Club A memberships (7) & invites (1)
select is(
  concat_ws('|',
    (select count(*)::text from public.club_memberships),
    (select count(*)::text from public.club_invites)
  ),
  '7|1',
  '40. Club Owner A reads all Club A memberships (7) and invites (1)'
);

-- 41. storage_club_role rejects non-UUID and path traversal, resolves club_owner on Club A
select is(
  concat_ws('|',
    coalesce(private.storage_club_role('not-a-uuid/foo.mp4'), 'NULL'),
    coalesce(private.storage_club_role('aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1/../secret.mp4'), 'NULL'),
    coalesce(private.storage_club_role('aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1/exercises/demo.mp4'), 'NULL')
  ),
  'NULL|NULL|club_owner',
  '41. storage_club_role blocks non-UUID/traversal and resolves club_owner on Club A'
);

reset role;

-- 42. Verify Club A renamed and Club B untouched
select is(
  concat_ws('|',
    (select name from public.clubs where id = 'aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1'),
    (select name from public.clubs where id = 'bbbbbbb2-bbbb-7bbb-8bbb-bbbbbbbbbbb2')
  ),
  'Club A Renamed|Club B',
  '42. Club Owner A updated Club A only; Club B remained untouched'
);

-- ---------------------------------------------------------------------------
-- I. Suspended Coach A Blocked Across All Resources (Test 43)
-- ---------------------------------------------------------------------------
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000001-0000-7000-8000-000000000009","role":"authenticated"}', true);

select is(
  concat_ws('|',
    (select count(*)::text from public.training_groups),
    (select count(*)::text from public.programs),
    (select count(*)::text from public.workout_sessions),
    (select count(*)::text from public.set_logs),
    (select count(*)::text from public.athlete_benchmarks),
    coalesce(private.storage_club_role('aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1/exercises/demo.mp4'), 'NULL')
  ),
  '0|0|0|0|0|NULL',
  '43. Suspended Coach A sees 0 resources across tables and storage_club_role'
);

-- ---------------------------------------------------------------------------
-- J. Demoted Coach A (active athlete with stale group_role='coach') (Test 44)
-- ---------------------------------------------------------------------------
reset role;
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000001-0000-7000-8000-000000000008","role":"authenticated"}', true);

update public.group_memberships
set assigned_tier = 'rx'
where group_id = 'aaaaaaa1-0000-7aaa-8aaa-000000000001'
  and user_id = '11111111-1111-7111-8111-111111111111';

select is(
  concat_ws('|',
    (select count(*)::text from public.workout_sessions),
    (select count(*)::text from public.group_memberships where user_id <> '00000001-0000-7000-8000-000000000008'),
    coalesce(private.storage_club_role('aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1/exercises/demo.mp4'), 'NULL')
  ),
  '0|0|athlete',
  '44. Demoted Coach A with stale group_role=coach retains only athlete privileges'
);

-- ---------------------------------------------------------------------------
-- K. Atomic publish_program_week RPC, Optimistic Concurrency & Non-Medical Boundary (Tests 45..53)
-- ---------------------------------------------------------------------------
reset role;

-- 45. publish_program_week runs as SECURITY INVOKER with empty search_path
select ok(
  exists (
    select 1
    from pg_proc p
    join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public'
      and p.proname = 'publish_program_week'
      and p.prosecdef = false
      and exists (
        select 1
        from unnest(coalesce(p.proconfig, '{}')) cfg
        where cfg in ('search_path=', 'search_path=""')
      )
  ),
  '45. public.publish_program_week must be SECURITY INVOKER with SET search_path = empty'
);

-- 46. Group Coach A cannot publish program week
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000001-0000-7000-8000-000000000003","role":"authenticated"}', true);

select throws_ok(
  $$
    select public.publish_program_week(
      'aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1'::uuid,
      'aaaaaaa1-1000-7aaa-8aaa-000000000003'::uuid,
      'aaaaaaa1-2000-7aaa-8aaa-000000000003'::uuid,
      1,
      array['aaaaaaa1-0000-7aaa-8aaa-000000000001'::uuid]
    )
  $$,
  '42501',
  null,
  '46. Group Coach A is forbidden from calling publish_program_week'
);

-- 47. Athlete A1 cannot publish program week
reset role;
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"11111111-1111-7111-8111-111111111111","role":"authenticated"}', true);

select throws_ok(
  $$
    select public.publish_program_week(
      'aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1'::uuid,
      'aaaaaaa1-1000-7aaa-8aaa-000000000003'::uuid,
      'aaaaaaa1-2000-7aaa-8aaa-000000000003'::uuid,
      1,
      array['aaaaaaa1-0000-7aaa-8aaa-000000000001'::uuid]
    )
  $$,
  '42501',
  null,
  '47. Athlete A1 is forbidden from calling publish_program_week'
);

-- 48. Head Coach A cannot publish to Club B training group
reset role;
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000001-0000-7000-8000-000000000002","role":"authenticated"}', true);

select throws_ok(
  $$
    select public.publish_program_week(
      'aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1'::uuid,
      'aaaaaaa1-1000-7aaa-8aaa-000000000003'::uuid,
      'aaaaaaa1-2000-7aaa-8aaa-000000000003'::uuid,
      1,
      array['bbbbbbb2-0000-7bbb-8bbb-000000000001'::uuid]
    )
  $$,
  '22023',
  null,
  '48. Head Coach A cannot publish a program week to a Club B group'
);

-- Add a mobility_flow block + hold_breath item to WT A Draft (Prog A Draft has requires_non_medical_ack = false)
insert into public.workout_blocks (id, club_id, workout_template_id, position, block_type, title)
values (
  'aaaaaaa1-4000-7aaa-8aaa-000000000099',
  'aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1',
  'aaaaaaa1-3000-7aaa-8aaa-000000000003',
  1,
  'mobility_flow',
  'Recovery Flow'
);

insert into public.block_items (id, club_id, workout_block_id, exercise_id, position, prescription_type, prescription)
values (
  'aaaaaaa1-5000-7aaa-8aaa-000000000099',
  'aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1',
  'aaaaaaa1-4000-7aaa-8aaa-000000000099',
  'eeeeeee0-0000-7000-8000-000000000001',
  0,
  'hold_breath',
  '{"schema_v":1,"sets":2,"hold_sec":60,"unilateral":true,"breath_cadence":"4-2-6"}'::jsonb
);

-- 49. Publishing mobility_flow / hold_breath without non-medical ack is rejected (22023)
select throws_ok(
  $$
    select public.publish_program_week(
      'aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1'::uuid,
      'aaaaaaa1-1000-7aaa-8aaa-000000000003'::uuid,
      'aaaaaaa1-2000-7aaa-8aaa-000000000003'::uuid,
      1,
      array['aaaaaaa1-0000-7aaa-8aaa-000000000001'::uuid, 'aaaaaaa1-0000-7aaa-8aaa-000000000002'::uuid],
      current_date,
      null,
      0,
      false
    )
  $$,
  '22023',
  null,
  '49. Publishing mobility/recovery block without non-medical ack is rejected'
);

-- 50. Publishing with expected_version=1 & non-medical ack succeeds atomically
-- Execute RPC in its own statement so follow-up SELECT observes committed DML snapshot (MVCC).
create temp table _test50_publish_result as
select public.publish_program_week(
  'aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1'::uuid,
  'aaaaaaa1-1000-7aaa-8aaa-000000000003'::uuid,
  'aaaaaaa1-2000-7aaa-8aaa-000000000003'::uuid,
  1,
  array['aaaaaaa1-0000-7aaa-8aaa-000000000001'::uuid, 'aaaaaaa1-0000-7aaa-8aaa-000000000002'::uuid],
  current_date,
  null,
  0,
  true
) as res;

select is(
  concat_ws('|',
    (select res->>'status' from _test50_publish_result),
    (select res->>'version' from _test50_publish_result),
    (select res->>'requires_non_medical_ack' from _test50_publish_result),
    (select res->>'published_template_count' from _test50_publish_result),
    (select jsonb_array_length(res->'assigned_group_ids')::text from _test50_publish_result),
    (select version::text from public.workout_templates where id = 'aaaaaaa1-3000-7aaa-8aaa-000000000003'),
    (select count(*)::text from public.program_assignments where program_id = 'aaaaaaa1-1000-7aaa-8aaa-000000000003')
  ),
  'published|2|true|1|2|2|2',
  '50. Atomic publish updates program, template versions, ack flag, and 2 assignments'
);

drop table _test50_publish_result;

-- 51. Replaying publish with stale expected_version=1 throws SQLSTATE 40001
select throws_ok(
  $$
    select public.publish_program_week(
      'aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1'::uuid,
      'aaaaaaa1-1000-7aaa-8aaa-000000000003'::uuid,
      'aaaaaaa1-2000-7aaa-8aaa-000000000003'::uuid,
      1,
      array['aaaaaaa1-0000-7aaa-8aaa-000000000001'::uuid],
      current_date,
      null,
      0,
      true
    )
  $$,
  '40001',
  null,
  '51. Stale optimistic version publish raises serialization conflict 40001'
);

-- 52. Newly published program is visible to Athlete A1
reset role;
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"11111111-1111-7111-8111-111111111111","role":"authenticated"}', true);

select is(
  concat_ws('|',
    (select count(*)::text from public.programs where id = 'aaaaaaa1-1000-7aaa-8aaa-000000000003'),
    (select count(*)::text from public.workout_templates where id = 'aaaaaaa1-3000-7aaa-8aaa-000000000003')
  ),
  '1|1',
  '52. Athlete A1 now reads newly published Prog A Draft and WT A Draft'
);

-- 53. Athlete B1 still reads 0 Club A programs after publish
reset role;
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"22222222-2222-7222-8222-222222222222","role":"authenticated"}', true);

select is(
  (select count(*)::text from public.programs where club_id = 'aaaaaaa1-aaaa-7aaa-8aaa-aaaaaaaaaaa1'),
  '0',
  '53. Athlete B1 still reads 0 Club A programs after publish'
);

select * from finish();
rollback;
