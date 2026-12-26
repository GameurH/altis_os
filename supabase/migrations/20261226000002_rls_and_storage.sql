-- ALTIS M01 RLS, Private RBAC Helpers, Security-Invoker Analytics View & Private Storage Policies
-- Enforces Supabase Security Checklist:
--   - RLS enabled on every public table
--   - Explicit `TO authenticated` (never deprecated auth.role(), never user_metadata)
--   - `(select auth.uid())` InitPlan caching
--   - `private` schema SECURITY DEFINER helpers with `SET search_path = ''`
--   - Both `USING` and `WITH CHECK` on every UPDATE policy (+ matching SELECT policy)
--   - `WITH (security_invoker = true)` on views

create schema if not exists private;
revoke all on schema private from public, anon;
grant usage on schema private to authenticated;

-- ---------------------------------------------------------------------------
-- 1. Non-Exposed RBAC Helpers (caller identity always derived from auth.uid())
-- ---------------------------------------------------------------------------
create or replace function private.club_role(p_club_id uuid)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select cm.role
  from public.club_memberships cm
  where cm.club_id = p_club_id
    and cm.user_id = (select auth.uid())
    and cm.status = 'active'
  limit 1;
$$;

create or replace function private.is_club_admin_or_head_coach(p_club_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.club_memberships cm
    where cm.club_id = p_club_id
      and cm.user_id = (select auth.uid())
      and cm.status = 'active'
      and cm.role in ('club_owner', 'head_coach')
  );
$$;

create or replace function private.is_group_coach(p_group_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.group_memberships gm
    join public.club_memberships cm
      on cm.club_id = gm.club_id and cm.user_id = gm.user_id and cm.status = 'active'
    where gm.group_id = p_group_id
      and gm.user_id = (select auth.uid())
      and gm.group_role = 'coach'
  );
$$;

create or replace function private.is_group_member(p_group_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.group_memberships gm
    join public.club_memberships cm
      on cm.club_id = gm.club_id and cm.user_id = gm.user_id and cm.status = 'active'
    where gm.group_id = p_group_id
      and gm.user_id = (select auth.uid())
  );
$$;

create or replace function private.can_read_athlete_in_club(p_club_id uuid, p_athlete_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select
    (select auth.uid()) = p_athlete_id
    or private.is_club_admin_or_head_coach(p_club_id)
    or exists (
      select 1
      from public.group_memberships coach_gm
      join public.group_memberships ath_gm
        on ath_gm.group_id = coach_gm.group_id and ath_gm.club_id = p_club_id
      where coach_gm.club_id = p_club_id
        and coach_gm.user_id = (select auth.uid())
        and coach_gm.group_role = 'coach'
        and ath_gm.user_id = p_athlete_id
    );
$$;

revoke all on function private.club_role(uuid) from public, anon;
revoke all on function private.is_club_admin_or_head_coach(uuid) from public, anon;
revoke all on function private.is_group_coach(uuid) from public, anon;
revoke all on function private.is_group_member(uuid) from public, anon;
revoke all on function private.can_read_athlete_in_club(uuid, uuid) from public, anon;

grant execute on function private.club_role(uuid) to authenticated;
grant execute on function private.is_club_admin_or_head_coach(uuid) to authenticated;
grant execute on function private.is_group_coach(uuid) to authenticated;
grant execute on function private.is_group_member(uuid) to authenticated;
grant execute on function private.can_read_athlete_in_club(uuid, uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- 2. Enable RLS on Every Table in `public`
-- ---------------------------------------------------------------------------
alter table public.clubs enable row level security;
alter table public.club_memberships enable row level security;
alter table public.training_groups enable row level security;
alter table public.group_memberships enable row level security;
alter table public.club_invites enable row level security;
alter table public.exercises enable row level security;
alter table public.programs enable row level security;
alter table public.program_assignments enable row level security;
alter table public.program_weeks enable row level security;
alter table public.workout_templates enable row level security;
alter table public.workout_blocks enable row level security;
alter table public.block_items enable row level security;
alter table public.workout_sessions enable row level security;
alter table public.set_logs enable row level security;
alter table public.athlete_benchmarks enable row level security;

-- ---------------------------------------------------------------------------
-- 3. Clubs & Memberships Policies
-- ---------------------------------------------------------------------------
create policy "clubs_select_member" on public.clubs
  for select to authenticated
  using ((select private.club_role(id)) is not null);

create policy "clubs_update_owner" on public.clubs
  for update to authenticated
  using ((select private.club_role(id)) = 'club_owner')
  with check ((select private.club_role(id)) = 'club_owner');

create policy "club_memberships_select" on public.club_memberships
  for select to authenticated
  using (
    user_id = (select auth.uid())
    or (select private.is_club_admin_or_head_coach(club_id))
  );

create policy "club_memberships_manage_owner" on public.club_memberships
  for all to authenticated
  using ((select private.club_role(club_id)) = 'club_owner')
  with check ((select private.club_role(club_id)) = 'club_owner');

-- ---------------------------------------------------------------------------
-- 4. Training Groups & Rosters
-- ---------------------------------------------------------------------------
create policy "training_groups_select" on public.training_groups
  for select to authenticated
  using (
    (select private.is_club_admin_or_head_coach(club_id))
    or (select private.is_group_member(id))
  );

create policy "training_groups_manage_coaches" on public.training_groups
  for all to authenticated
  using ((select private.is_club_admin_or_head_coach(club_id)))
  with check ((select private.is_club_admin_or_head_coach(club_id)));

create policy "group_memberships_select" on public.group_memberships
  for select to authenticated
  using (
    user_id = (select auth.uid())
    or (select private.is_club_admin_or_head_coach(club_id))
    or (select private.is_group_coach(group_id))
  );

create policy "group_memberships_manage" on public.group_memberships
  for all to authenticated
  using (
    (select private.is_club_admin_or_head_coach(club_id))
    or (select private.is_group_coach(group_id))
  )
  with check (
    (select private.is_club_admin_or_head_coach(club_id))
    or (select private.is_group_coach(group_id))
  );

-- Club invites are read by owners/head coaches; mutations happen via Edge Functions
create policy "club_invites_select_admins" on public.club_invites
  for select to authenticated
  using ((select private.is_club_admin_or_head_coach(club_id)));

-- ---------------------------------------------------------------------------
-- 5. Exercise Library & Multi-Category Programs
-- ---------------------------------------------------------------------------
create policy "exercises_select" on public.exercises
  for select to authenticated
  using (
    club_id is null
    or (select private.club_role(club_id)) is not null
  );

create policy "exercises_manage_coaches" on public.exercises
  for all to authenticated
  using (
    club_id is not null
    and (select private.club_role(club_id)) in ('club_owner', 'head_coach', 'group_coach')
  )
  with check (
    club_id is not null
    and (select private.club_role(club_id)) in ('club_owner', 'head_coach', 'group_coach')
  );

create policy "programs_select" on public.programs
  for select to authenticated
  using (
    (select private.club_role(club_id)) in ('club_owner', 'head_coach', 'group_coach')
    or (
      status = 'published'
      and exists (
        select 1
        from public.program_assignments pa
        where pa.program_id = programs.id
          and pa.club_id = programs.club_id
          and (select private.is_group_member(pa.group_id))
      )
    )
  );

create policy "programs_manage_coaches" on public.programs
  for all to authenticated
  using ((select private.club_role(club_id)) in ('club_owner', 'head_coach'))
  with check ((select private.club_role(club_id)) in ('club_owner', 'head_coach'));

create policy "program_assignments_select" on public.program_assignments
  for select to authenticated
  using (
    (select private.club_role(club_id)) in ('club_owner', 'head_coach')
    or (select private.is_group_member(group_id))
  );

create policy "program_assignments_manage" on public.program_assignments
  for all to authenticated
  using ((select private.club_role(club_id)) in ('club_owner', 'head_coach'))
  with check ((select private.club_role(club_id)) in ('club_owner', 'head_coach'));

-- Weeks, Templates, Blocks, Block Items follow club coach manage + assigned-group read
create policy "program_weeks_select" on public.program_weeks
  for select to authenticated
  using ((select private.club_role(club_id)) is not null);

create policy "program_weeks_manage" on public.program_weeks
  for all to authenticated
  using ((select private.club_role(club_id)) in ('club_owner', 'head_coach', 'group_coach'))
  with check ((select private.club_role(club_id)) in ('club_owner', 'head_coach', 'group_coach'));

create policy "workout_templates_select" on public.workout_templates
  for select to authenticated
  using ((select private.club_role(club_id)) is not null);

create policy "workout_templates_manage" on public.workout_templates
  for all to authenticated
  using ((select private.club_role(club_id)) in ('club_owner', 'head_coach', 'group_coach'))
  with check ((select private.club_role(club_id)) in ('club_owner', 'head_coach', 'group_coach'));

create policy "workout_blocks_select" on public.workout_blocks
  for select to authenticated
  using ((select private.club_role(club_id)) is not null);

create policy "workout_blocks_manage" on public.workout_blocks
  for all to authenticated
  using ((select private.club_role(club_id)) in ('club_owner', 'head_coach', 'group_coach'))
  with check ((select private.club_role(club_id)) in ('club_owner', 'head_coach', 'group_coach'));

create policy "block_items_select" on public.block_items
  for select to authenticated
  using ((select private.club_role(club_id)) is not null);

create policy "block_items_manage" on public.block_items
  for all to authenticated
  using ((select private.club_role(club_id)) in ('club_owner', 'head_coach', 'group_coach'))
  with check ((select private.club_role(club_id)) in ('club_owner', 'head_coach', 'group_coach'));

-- ---------------------------------------------------------------------------
-- 6. Athlete Execution Logs & Benchmarks (Strict Ownership + Coach Group Read)
-- ---------------------------------------------------------------------------
create policy "workout_sessions_select" on public.workout_sessions
  for select to authenticated
  using ((select private.can_read_athlete_in_club(club_id, athlete_id)));

create policy "workout_sessions_insert_self" on public.workout_sessions
  for insert to authenticated
  with check (
    athlete_id = (select auth.uid())
    and (select private.is_group_member(group_id))
    and (select private.club_role(club_id)) is not null
  );

create policy "workout_sessions_update_self" on public.workout_sessions
  for update to authenticated
  using (athlete_id = (select auth.uid()))
  with check (
    athlete_id = (select auth.uid())
    and (select private.club_role(club_id)) is not null
  );

create policy "set_logs_select" on public.set_logs
  for select to authenticated
  using (
    exists (
      select 1
      from public.workout_sessions ws
      where ws.id = set_logs.workout_session_id
        and ws.club_id = set_logs.club_id
        and (select private.can_read_athlete_in_club(ws.club_id, ws.athlete_id))
    )
  );

create policy "set_logs_insert_self" on public.set_logs
  for insert to authenticated
  with check (
    exists (
      select 1
      from public.workout_sessions ws
      where ws.id = set_logs.workout_session_id
        and ws.club_id = set_logs.club_id
        and ws.athlete_id = (select auth.uid())
    )
  );

create policy "set_logs_update_self" on public.set_logs
  for update to authenticated
  using (
    exists (
      select 1
      from public.workout_sessions ws
      where ws.id = set_logs.workout_session_id
        and ws.club_id = set_logs.club_id
        and ws.athlete_id = (select auth.uid())
    )
  )
  with check (
    exists (
      select 1
      from public.workout_sessions ws
      where ws.id = set_logs.workout_session_id
        and ws.club_id = set_logs.club_id
        and ws.athlete_id = (select auth.uid())
    )
  );

create policy "athlete_benchmarks_select" on public.athlete_benchmarks
  for select to authenticated
  using ((select private.can_read_athlete_in_club(club_id, athlete_id)));

create policy "athlete_benchmarks_write_self" on public.athlete_benchmarks
  for insert to authenticated
  with check (
    athlete_id = (select auth.uid())
    and (select private.club_role(club_id)) is not null
  );

create policy "athlete_benchmarks_update_self" on public.athlete_benchmarks
  for update to authenticated
  using (athlete_id = (select auth.uid()))
  with check (
    athlete_id = (select auth.uid())
    and (select private.club_role(club_id)) is not null
  );

-- ---------------------------------------------------------------------------
-- 7. Security-Invoker Adherence View (Respects Caller RLS)
-- ---------------------------------------------------------------------------
create or replace view public.group_adherence_7d
with (security_invoker = true)
as
select
  ws.club_id,
  ws.group_id,
  ws.athlete_id,
  count(*) filter (where ws.status = 'completed') as completed_sessions,
  round(avg(ws.readiness_score)::numeric, 2) as avg_readiness,
  round(avg(ws.soreness_score)::numeric, 2) as avg_soreness,
  round(avg(ws.session_rpe)::numeric, 2) as avg_session_rpe
from public.workout_sessions ws
where ws.scheduled_for >= (current_date - interval '7 days')
group by ws.club_id, ws.group_id, ws.athlete_id;

-- ---------------------------------------------------------------------------
-- 8. Private Storage Bucket `club-media` (Upsert requires SELECT + INSERT + UPDATE)
-- ---------------------------------------------------------------------------
insert into storage.buckets (id, name, public)
values ('club-media', 'club-media', false)
on conflict (id) do nothing;

create policy "club_media_select_members" on storage.objects
  for select to authenticated
  using (
    bucket_id = 'club-media'
    and (select private.club_role((storage.foldername(name))[1]::uuid)) is not null
  );

create policy "club_media_insert_coaches" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'club-media'
    and (select private.club_role((storage.foldername(name))[1]::uuid))
      in ('club_owner', 'head_coach', 'group_coach')
  );

create policy "club_media_update_coaches" on storage.objects
  for update to authenticated
  using (
    bucket_id = 'club-media'
    and (select private.club_role((storage.foldername(name))[1]::uuid))
      in ('club_owner', 'head_coach', 'group_coach')
  )
  with check (
    bucket_id = 'club-media'
    and (select private.club_role((storage.foldername(name))[1]::uuid))
      in ('club_owner', 'head_coach', 'group_coach')
  );

create policy "club_media_delete_owner" on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'club-media'
    and (select private.club_role((storage.foldername(name))[1]::uuid)) = 'club_owner'
  );
