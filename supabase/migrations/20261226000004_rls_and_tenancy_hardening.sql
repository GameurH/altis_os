-- ALTIS M01 Forward-Only RLS, Composite Tenant Integrity & Advisors Hardening (DATA-1 / DATA-2)
-- Never modify merged migrations 001..003; all hardening lives here.
-- Resolves:
--   1. Composite (club_id, id) unique keys & composite FKs eliminating cross-club FK injection.
--   2. Full non-partial leading indexes covering 100% of foreign keys (0 unindexed FKs, 0 duplicates).
--   3. Cross-club exercise scope trigger on block_items, set_logs, athlete_benchmarks + reassignment guard on exercises.
--   4. Hardened private RBAC helpers (active-membership & role checks, program hierarchy scoping, safe Storage UUID parsing).
--   5. Replaces every FOR ALL policy with explicit INSERT/UPDATE/DELETE policies (0 multiple_permissive_policies warnings).
--   6. Enforces same-athlete source_session_id ownership on athlete_benchmarks.
--   7. Hardens SECURITY INVOKER public.sync_push_batch (NULL/type checks, clock-skew bounds, partial-update preservation, athlete_benchmark support).

-- ---------------------------------------------------------------------------
-- 1. Composite Tenant Unique Constraints & Foreign Keys
-- ---------------------------------------------------------------------------
alter table public.training_groups
  add constraint training_groups_club_id_id_key unique (club_id, id);

alter table public.programs
  add constraint programs_club_id_id_key unique (club_id, id);

alter table public.program_weeks
  add constraint program_weeks_club_id_id_key unique (club_id, id);

alter table public.workout_templates
  add constraint workout_templates_club_id_id_key unique (club_id, id);

alter table public.workout_blocks
  add constraint workout_blocks_club_id_id_key unique (club_id, id);

alter table public.block_items
  add constraint block_items_club_id_id_key unique (club_id, id);

alter table public.workout_sessions
  add constraint workout_sessions_club_id_id_key unique (club_id, id);

-- group_memberships: enforce group and user both belong to the same club
alter table public.group_memberships
  drop constraint group_memberships_group_id_fkey,
  add constraint group_memberships_club_group_fkey
    foreign key (club_id, group_id)
    references public.training_groups(club_id, id)
    on delete cascade,
  add constraint group_memberships_club_user_fkey
    foreign key (club_id, user_id)
    references public.club_memberships(club_id, user_id)
    on delete cascade;

-- club_invites: Postgres 15 column-list ON DELETE SET NULL keeps club_id intact
alter table public.club_invites
  drop constraint club_invites_group_id_fkey,
  add constraint club_invites_club_group_fkey
    foreign key (club_id, group_id)
    references public.training_groups(club_id, id)
    on delete set null (group_id);

-- program_assignments
alter table public.program_assignments
  drop constraint program_assignments_program_id_fkey,
  drop constraint program_assignments_group_id_fkey,
  add constraint program_assignments_club_program_fkey
    foreign key (club_id, program_id)
    references public.programs(club_id, id)
    on delete cascade,
  add constraint program_assignments_club_group_fkey
    foreign key (club_id, group_id)
    references public.training_groups(club_id, id)
    on delete cascade;

-- program_weeks
alter table public.program_weeks
  drop constraint program_weeks_program_id_fkey,
  add constraint program_weeks_club_program_fkey
    foreign key (club_id, program_id)
    references public.programs(club_id, id)
    on delete cascade;

-- workout_templates
alter table public.workout_templates
  drop constraint workout_templates_program_week_id_fkey,
  add constraint workout_templates_club_week_fkey
    foreign key (club_id, program_week_id)
    references public.program_weeks(club_id, id)
    on delete cascade;

-- workout_blocks
alter table public.workout_blocks
  drop constraint workout_blocks_workout_template_id_fkey,
  add constraint workout_blocks_club_template_fkey
    foreign key (club_id, workout_template_id)
    references public.workout_templates(club_id, id)
    on delete cascade;

-- block_items
alter table public.block_items
  drop constraint block_items_workout_block_id_fkey,
  add constraint block_items_club_block_fkey
    foreign key (club_id, workout_block_id)
    references public.workout_blocks(club_id, id)
    on delete cascade;

-- workout_sessions
alter table public.workout_sessions
  drop constraint workout_sessions_group_id_fkey,
  drop constraint workout_sessions_workout_template_id_fkey,
  add constraint workout_sessions_club_group_fkey
    foreign key (club_id, group_id)
    references public.training_groups(club_id, id)
    on delete restrict,
  add constraint workout_sessions_club_template_fkey
    foreign key (club_id, workout_template_id)
    references public.workout_templates(club_id, id)
    on delete set null (workout_template_id);

-- set_logs
alter table public.set_logs
  drop constraint set_logs_workout_session_id_fkey,
  drop constraint set_logs_workout_block_id_fkey,
  drop constraint set_logs_block_item_id_fkey,
  add constraint set_logs_club_session_fkey
    foreign key (club_id, workout_session_id)
    references public.workout_sessions(club_id, id)
    on delete cascade,
  add constraint set_logs_club_block_fkey
    foreign key (club_id, workout_block_id)
    references public.workout_blocks(club_id, id)
    on delete set null (workout_block_id),
  add constraint set_logs_club_item_fkey
    foreign key (club_id, block_item_id)
    references public.block_items(club_id, id)
    on delete set null (block_item_id);

-- athlete_benchmarks
alter table public.athlete_benchmarks
  drop constraint athlete_benchmarks_source_session_id_fkey,
  add constraint athlete_benchmarks_club_source_fkey
    foreign key (club_id, source_session_id)
    references public.workout_sessions(club_id, id)
    on delete set null (source_session_id);

-- ---------------------------------------------------------------------------
-- 2. Full Non-Partial Leading Indexes for Every Foreign Key
-- ---------------------------------------------------------------------------
drop index public.club_memberships_club_id_idx;
create index club_memberships_user_id_idx
  on public.club_memberships (user_id);

create index group_memberships_club_user_idx
  on public.group_memberships (club_id, user_id);

drop index public.club_invites_group_id_idx;
create index club_invites_club_group_idx
  on public.club_invites (club_id, group_id);

drop index public.program_assignments_club_idx;
drop index public.program_assignments_program_idx;
create index program_assignments_club_program_idx
  on public.program_assignments (club_id, program_id);
create index program_assignments_club_group_start_idx
  on public.program_assignments (club_id, group_id, starts_on desc);

drop index public.program_weeks_club_idx;
create index program_weeks_club_program_idx
  on public.program_weeks (club_id, program_id);

drop index public.workout_templates_week_day_idx;
create index workout_templates_club_week_day_idx
  on public.workout_templates (club_id, program_week_id, day_of_week);

drop index public.workout_blocks_club_idx;
create index workout_blocks_club_template_pos_idx
  on public.workout_blocks (club_id, workout_template_id, position);

drop index public.block_items_club_idx;
create index block_items_club_block_pos_idx
  on public.block_items (club_id, workout_block_id, position);

drop index public.workout_sessions_template_idx;
create index workout_sessions_club_template_idx
  on public.workout_sessions (club_id, workout_template_id);

drop index public.set_logs_club_idx;
drop index public.set_logs_block_idx;
drop index public.set_logs_item_idx;
create index set_logs_club_session_idx
  on public.set_logs (club_id, workout_session_id, set_index);
create index set_logs_club_block_idx
  on public.set_logs (club_id, workout_block_id);
create index set_logs_club_item_idx
  on public.set_logs (club_id, block_item_id);

drop index public.athlete_benchmarks_club_idx;
drop index public.athlete_benchmarks_source_idx;
create index athlete_benchmarks_club_source_idx
  on public.athlete_benchmarks (club_id, source_session_id);
create index athlete_benchmarks_exercise_idx
  on public.athlete_benchmarks (exercise_id);

-- ---------------------------------------------------------------------------
-- 3. Exercise Cross-Club Scope & Reassignment Triggers
--    Allows global seed exercises (club_id IS NULL) or same-club exercises only,
--    and prevents reassigning exercises.club_id while referenced by another club.
-- ---------------------------------------------------------------------------
create or replace function private.enforce_exercise_club_scope()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not exists (
    select 1
    from public.exercises e
    where e.id = new.exercise_id
      and (e.club_id is null or e.club_id = new.club_id)
  ) then
    raise exception 'Exercise % does not belong to club % or global seed library',
      new.exercise_id, new.club_id
      using errcode = '42501';
  end if;
  return new;
end;
$$;

create or replace function private.prevent_exercise_club_reassignment()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.club_id is distinct from old.club_id then
    if new.club_id is not null and (
      exists (
        select 1 from public.block_items bi
        where bi.exercise_id = new.id and bi.club_id <> new.club_id
      )
      or exists (
        select 1 from public.set_logs sl
        where sl.exercise_id = new.id and sl.club_id <> new.club_id
      )
      or exists (
        select 1 from public.athlete_benchmarks ab
        where ab.exercise_id = new.id and ab.club_id <> new.club_id
      )
    ) then
      raise exception 'Cannot reassign exercise % to club % while referenced by another club',
        new.id, new.club_id
        using errcode = '42501';
    end if;
  end if;
  return new;
end;
$$;

revoke all on function private.enforce_exercise_club_scope() from public, anon, authenticated;
revoke all on function private.prevent_exercise_club_reassignment() from public, anon, authenticated;

create trigger block_items_enforce_exercise_scope
  before insert or update of club_id, exercise_id on public.block_items
  for each row execute function private.enforce_exercise_club_scope();

create trigger set_logs_enforce_exercise_scope
  before insert or update of club_id, exercise_id on public.set_logs
  for each row execute function private.enforce_exercise_club_scope();

create trigger athlete_benchmarks_enforce_exercise_scope
  before insert or update of club_id, exercise_id on public.athlete_benchmarks
  for each row execute function private.enforce_exercise_club_scope();

create trigger exercises_prevent_club_reassignment
  before update of club_id on public.exercises
  for each row execute function private.prevent_exercise_club_reassignment();

-- ---------------------------------------------------------------------------
-- 4. Hardened Private RBAC & Storage Helpers
-- ---------------------------------------------------------------------------
-- Requires active club membership AND coach-level club role (blocks demoted stale group_role='coach').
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
    join public.training_groups tg
      on tg.id = gm.group_id and tg.club_id = gm.club_id
    join public.club_memberships cm
      on cm.club_id = gm.club_id
      and cm.user_id = gm.user_id
      and cm.status = 'active'
      and cm.role in ('club_owner', 'head_coach', 'group_coach')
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
    join public.training_groups tg
      on tg.id = gm.group_id and tg.club_id = gm.club_id
    join public.club_memberships cm
      on cm.club_id = gm.club_id and cm.user_id = gm.user_id and cm.status = 'active'
    where gm.group_id = p_group_id
      and gm.user_id = (select auth.uid())
  );
$$;

-- Fixes suspended-user leak AND stale demoted group_coach leak.
create or replace function private.can_read_athlete_in_club(p_club_id uuid, p_athlete_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select
    private.club_role(p_club_id) is not null
    and (
      (select auth.uid()) = p_athlete_id
      or private.is_club_admin_or_head_coach(p_club_id)
      or (
        private.club_role(p_club_id) in ('club_owner', 'head_coach', 'group_coach')
        and exists (
          select 1
          from public.group_memberships coach_gm
          join public.group_memberships ath_gm
            on ath_gm.group_id = coach_gm.group_id and ath_gm.club_id = p_club_id
          where coach_gm.club_id = p_club_id
            and coach_gm.user_id = (select auth.uid())
            and coach_gm.group_role = 'coach'
            and ath_gm.user_id = p_athlete_id
        )
      )
    );
$$;

create or replace function private.can_read_program(p_club_id uuid, p_program_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select
    private.club_role(p_club_id) in ('club_owner', 'head_coach', 'group_coach')
    or (
      private.club_role(p_club_id) = 'athlete'
      and exists (
        select 1
        from public.programs p
        join public.program_assignments pa
          on pa.program_id = p.id and pa.club_id = p.club_id
        join public.group_memberships gm
          on gm.group_id = pa.group_id and gm.club_id = pa.club_id
        where p.id = p_program_id
          and p.club_id = p_club_id
          and p.status = 'published'
          and gm.user_id = (select auth.uid())
      )
    );
$$;

create or replace function private.can_edit_program(p_club_id uuid, p_program_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select
    private.is_club_admin_or_head_coach(p_club_id)
    or (
      private.club_role(p_club_id) = 'group_coach'
      and exists (
        select 1
        from public.programs p
        where p.id = p_program_id
          and p.club_id = p_club_id
          and (
            p.status = 'draft'
            or exists (
              select 1
              from public.program_assignments pa
              join public.group_memberships gm
                on gm.group_id = pa.group_id and gm.club_id = pa.club_id
              where pa.program_id = p.id
                and pa.club_id = p.club_id
                and gm.user_id = (select auth.uid())
                and gm.group_role = 'coach'
            )
          )
      )
    );
$$;

create or replace function private.can_read_program_week(p_club_id uuid, p_program_week_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.program_weeks pw
    where pw.id = p_program_week_id
      and pw.club_id = p_club_id
      and private.can_read_program(pw.club_id, pw.program_id)
  );
$$;

create or replace function private.can_edit_program_week(p_club_id uuid, p_program_week_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.program_weeks pw
    where pw.id = p_program_week_id
      and pw.club_id = p_club_id
      and private.can_edit_program(pw.club_id, pw.program_id)
  );
$$;

create or replace function private.can_read_workout_template(p_club_id uuid, p_workout_template_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.workout_templates wt
    join public.program_weeks pw
      on pw.id = wt.program_week_id and pw.club_id = wt.club_id
    where wt.id = p_workout_template_id
      and wt.club_id = p_club_id
      and private.can_read_program(pw.club_id, pw.program_id)
  );
$$;

create or replace function private.can_edit_workout_template(p_club_id uuid, p_workout_template_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.workout_templates wt
    join public.program_weeks pw
      on pw.id = wt.program_week_id and pw.club_id = wt.club_id
    where wt.id = p_workout_template_id
      and wt.club_id = p_club_id
      and private.can_edit_program(pw.club_id, pw.program_id)
  );
$$;

create or replace function private.can_read_workout_block(p_club_id uuid, p_workout_block_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.workout_blocks wb
    join public.workout_templates wt
      on wt.id = wb.workout_template_id and wt.club_id = wb.club_id
    join public.program_weeks pw
      on pw.id = wt.program_week_id and pw.club_id = wt.club_id
    where wb.id = p_workout_block_id
      and wb.club_id = p_club_id
      and private.can_read_program(pw.club_id, pw.program_id)
  );
$$;

create or replace function private.can_edit_workout_block(p_club_id uuid, p_workout_block_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.workout_blocks wb
    join public.workout_templates wt
      on wt.id = wb.workout_template_id and wt.club_id = wb.club_id
    join public.program_weeks pw
      on pw.id = wt.program_week_id and pw.club_id = wt.club_id
    where wb.id = p_workout_block_id
      and wb.club_id = p_club_id
      and private.can_edit_program(pw.club_id, pw.program_id)
  );
$$;

create or replace function private.storage_club_role(p_object_name text)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select case
    when p_object_name is not null
      and position('/' in p_object_name) > 1
      and p_object_name !~ '(^|/)\.\.(/|$)'
      and split_part(p_object_name, '/', 1) ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
    then private.club_role(split_part(p_object_name, '/', 1)::uuid)
    else null
  end;
$$;

revoke all on function private.can_read_program(uuid, uuid) from public, anon;
revoke all on function private.can_edit_program(uuid, uuid) from public, anon;
revoke all on function private.can_read_program_week(uuid, uuid) from public, anon;
revoke all on function private.can_edit_program_week(uuid, uuid) from public, anon;
revoke all on function private.can_read_workout_template(uuid, uuid) from public, anon;
revoke all on function private.can_edit_workout_template(uuid, uuid) from public, anon;
revoke all on function private.can_read_workout_block(uuid, uuid) from public, anon;
revoke all on function private.can_edit_workout_block(uuid, uuid) from public, anon;
revoke all on function private.storage_club_role(text) from public, anon;

grant execute on function private.can_read_program(uuid, uuid) to authenticated;
grant execute on function private.can_edit_program(uuid, uuid) to authenticated;
grant execute on function private.can_read_program_week(uuid, uuid) to authenticated;
grant execute on function private.can_edit_program_week(uuid, uuid) to authenticated;
grant execute on function private.can_read_workout_template(uuid, uuid) to authenticated;
grant execute on function private.can_edit_workout_template(uuid, uuid) to authenticated;
grant execute on function private.can_read_workout_block(uuid, uuid) to authenticated;
grant execute on function private.can_edit_workout_block(uuid, uuid) to authenticated;
grant execute on function private.storage_club_role(text) to authenticated;

-- ---------------------------------------------------------------------------
-- 5. Eliminate ALL multiple_permissive_policies & Harden Role Policies
-- ---------------------------------------------------------------------------

-- club_memberships
drop policy "club_memberships_manage_owner" on public.club_memberships;

create policy "club_memberships_insert_owner" on public.club_memberships
  for insert to authenticated
  with check ((select private.club_role(club_id)) = 'club_owner');

create policy "club_memberships_update_owner" on public.club_memberships
  for update to authenticated
  using ((select private.club_role(club_id)) = 'club_owner')
  with check ((select private.club_role(club_id)) = 'club_owner');

create policy "club_memberships_delete_owner" on public.club_memberships
  for delete to authenticated
  using ((select private.club_role(club_id)) = 'club_owner');

-- training_groups
drop policy "training_groups_manage_coaches" on public.training_groups;

create policy "training_groups_insert_coaches" on public.training_groups
  for insert to authenticated
  with check ((select private.is_club_admin_or_head_coach(club_id)));

create policy "training_groups_update_coaches" on public.training_groups
  for update to authenticated
  using ((select private.is_club_admin_or_head_coach(club_id)))
  with check ((select private.is_club_admin_or_head_coach(club_id)));

create policy "training_groups_delete_coaches" on public.training_groups
  for delete to authenticated
  using ((select private.is_club_admin_or_head_coach(club_id)));

-- group_memberships (group_coach may only manage athlete rows, never coaches)
drop policy "group_memberships_select" on public.group_memberships;
drop policy "group_memberships_manage" on public.group_memberships;

create policy "group_memberships_select" on public.group_memberships
  for select to authenticated
  using (
    (user_id = (select auth.uid()) and (select private.club_role(club_id)) is not null)
    or (select private.is_club_admin_or_head_coach(club_id))
    or (select private.is_group_coach(group_id))
  );

create policy "group_memberships_insert" on public.group_memberships
  for insert to authenticated
  with check (
    (select private.is_club_admin_or_head_coach(club_id))
    or ((select private.is_group_coach(group_id)) and group_role = 'athlete')
  );

create policy "group_memberships_update" on public.group_memberships
  for update to authenticated
  using (
    (select private.is_club_admin_or_head_coach(club_id))
    or ((select private.is_group_coach(group_id)) and group_role = 'athlete')
  )
  with check (
    (select private.is_club_admin_or_head_coach(club_id))
    or ((select private.is_group_coach(group_id)) and group_role = 'athlete')
  );

create policy "group_memberships_delete" on public.group_memberships
  for delete to authenticated
  using (
    (select private.is_club_admin_or_head_coach(club_id))
    or ((select private.is_group_coach(group_id)) and group_role = 'athlete')
  );

-- exercises
drop policy "exercises_manage_coaches" on public.exercises;

create policy "exercises_insert_coaches" on public.exercises
  for insert to authenticated
  with check (
    club_id is not null
    and (select private.club_role(club_id)) in ('club_owner', 'head_coach', 'group_coach')
  );

create policy "exercises_update_coaches" on public.exercises
  for update to authenticated
  using (
    club_id is not null
    and (select private.club_role(club_id)) in ('club_owner', 'head_coach', 'group_coach')
  )
  with check (
    club_id is not null
    and (select private.club_role(club_id)) in ('club_owner', 'head_coach', 'group_coach')
  );

create policy "exercises_delete_coaches" on public.exercises
  for delete to authenticated
  using (
    club_id is not null
    and (select private.club_role(club_id)) in ('club_owner', 'head_coach', 'group_coach')
  );

-- programs
drop policy "programs_select" on public.programs;
drop policy "programs_manage_coaches" on public.programs;

create policy "programs_select" on public.programs
  for select to authenticated
  using ((select private.can_read_program(club_id, id)));

create policy "programs_insert_coaches" on public.programs
  for insert to authenticated
  with check ((select private.is_club_admin_or_head_coach(club_id)));

create policy "programs_update_coaches" on public.programs
  for update to authenticated
  using ((select private.is_club_admin_or_head_coach(club_id)))
  with check ((select private.is_club_admin_or_head_coach(club_id)));

create policy "programs_delete_coaches" on public.programs
  for delete to authenticated
  using ((select private.is_club_admin_or_head_coach(club_id)));

-- program_assignments
drop policy "program_assignments_manage" on public.program_assignments;

create policy "program_assignments_insert" on public.program_assignments
  for insert to authenticated
  with check ((select private.is_club_admin_or_head_coach(club_id)));

create policy "program_assignments_update" on public.program_assignments
  for update to authenticated
  using ((select private.is_club_admin_or_head_coach(club_id)))
  with check ((select private.is_club_admin_or_head_coach(club_id)));

create policy "program_assignments_delete" on public.program_assignments
  for delete to authenticated
  using ((select private.is_club_admin_or_head_coach(club_id)));

-- program_weeks
drop policy "program_weeks_select" on public.program_weeks;
drop policy "program_weeks_manage" on public.program_weeks;

create policy "program_weeks_select" on public.program_weeks
  for select to authenticated
  using ((select private.can_read_program(club_id, program_id)));

create policy "program_weeks_insert" on public.program_weeks
  for insert to authenticated
  with check ((select private.can_edit_program(club_id, program_id)));

create policy "program_weeks_update" on public.program_weeks
  for update to authenticated
  using ((select private.can_edit_program(club_id, program_id)))
  with check ((select private.can_edit_program(club_id, program_id)));

create policy "program_weeks_delete" on public.program_weeks
  for delete to authenticated
  using ((select private.can_edit_program(club_id, program_id)));

-- workout_templates
drop policy "workout_templates_select" on public.workout_templates;
drop policy "workout_templates_manage" on public.workout_templates;

create policy "workout_templates_select" on public.workout_templates
  for select to authenticated
  using ((select private.can_read_program_week(club_id, program_week_id)));

create policy "workout_templates_insert" on public.workout_templates
  for insert to authenticated
  with check ((select private.can_edit_program_week(club_id, program_week_id)));

create policy "workout_templates_update" on public.workout_templates
  for update to authenticated
  using ((select private.can_edit_program_week(club_id, program_week_id)))
  with check ((select private.can_edit_program_week(club_id, program_week_id)));

create policy "workout_templates_delete" on public.workout_templates
  for delete to authenticated
  using ((select private.can_edit_program_week(club_id, program_week_id)));

-- workout_blocks
drop policy "workout_blocks_select" on public.workout_blocks;
drop policy "workout_blocks_manage" on public.workout_blocks;

create policy "workout_blocks_select" on public.workout_blocks
  for select to authenticated
  using ((select private.can_read_workout_template(club_id, workout_template_id)));

create policy "workout_blocks_insert" on public.workout_blocks
  for insert to authenticated
  with check ((select private.can_edit_workout_template(club_id, workout_template_id)));

create policy "workout_blocks_update" on public.workout_blocks
  for update to authenticated
  using ((select private.can_edit_workout_template(club_id, workout_template_id)))
  with check ((select private.can_edit_workout_template(club_id, workout_template_id)));

create policy "workout_blocks_delete" on public.workout_blocks
  for delete to authenticated
  using ((select private.can_edit_workout_template(club_id, workout_template_id)));

-- block_items
drop policy "block_items_select" on public.block_items;
drop policy "block_items_manage" on public.block_items;

create policy "block_items_select" on public.block_items
  for select to authenticated
  using ((select private.can_read_workout_block(club_id, workout_block_id)));

create policy "block_items_insert" on public.block_items
  for insert to authenticated
  with check ((select private.can_edit_workout_block(club_id, workout_block_id)));

create policy "block_items_update" on public.block_items
  for update to authenticated
  using ((select private.can_edit_workout_block(club_id, workout_block_id)))
  with check ((select private.can_edit_workout_block(club_id, workout_block_id)));

create policy "block_items_delete" on public.block_items
  for delete to authenticated
  using ((select private.can_edit_workout_block(club_id, workout_block_id)));

-- workout_sessions (require active membership + group membership on update)
drop policy "workout_sessions_update_self" on public.workout_sessions;

create policy "workout_sessions_update_self" on public.workout_sessions
  for update to authenticated
  using (
    athlete_id = (select auth.uid())
    and (select private.club_role(club_id)) is not null
  )
  with check (
    athlete_id = (select auth.uid())
    and (select private.club_role(club_id)) is not null
    and (select private.is_group_member(group_id))
  );

-- set_logs (require active membership on insert & soft-delete/update)
drop policy "set_logs_insert_self" on public.set_logs;
drop policy "set_logs_update_self" on public.set_logs;

create policy "set_logs_insert_self" on public.set_logs
  for insert to authenticated
  with check (
    (select private.club_role(club_id)) is not null
    and exists (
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
    (select private.club_role(club_id)) is not null
    and exists (
      select 1
      from public.workout_sessions ws
      where ws.id = set_logs.workout_session_id
        and ws.club_id = set_logs.club_id
        and ws.athlete_id = (select auth.uid())
    )
  )
  with check (
    (select private.club_role(club_id)) is not null
    and exists (
      select 1
      from public.workout_sessions ws
      where ws.id = set_logs.workout_session_id
        and ws.club_id = set_logs.club_id
        and ws.athlete_id = (select auth.uid())
    )
  );

-- athlete_benchmarks (enforce active membership AND same-athlete source_session_id ownership)
drop policy "athlete_benchmarks_write_self" on public.athlete_benchmarks;
drop policy "athlete_benchmarks_update_self" on public.athlete_benchmarks;

create policy "athlete_benchmarks_write_self" on public.athlete_benchmarks
  for insert to authenticated
  with check (
    athlete_id = (select auth.uid())
    and (select private.club_role(club_id)) is not null
    and (
      source_session_id is null
      or exists (
        select 1
        from public.workout_sessions ws
        where ws.id = athlete_benchmarks.source_session_id
          and ws.club_id = athlete_benchmarks.club_id
          and ws.athlete_id = (select auth.uid())
      )
    )
  );

create policy "athlete_benchmarks_update_self" on public.athlete_benchmarks
  for update to authenticated
  using (
    athlete_id = (select auth.uid())
    and (select private.club_role(club_id)) is not null
  )
  with check (
    athlete_id = (select auth.uid())
    and (select private.club_role(club_id)) is not null
    and (
      source_session_id is null
      or exists (
        select 1
        from public.workout_sessions ws
        where ws.id = athlete_benchmarks.source_session_id
          and ws.club_id = athlete_benchmarks.club_id
          and ws.athlete_id = (select auth.uid())
      )
    )
  );

create policy "athlete_benchmarks_delete_self" on public.athlete_benchmarks
  for delete to authenticated
  using (
    athlete_id = (select auth.uid())
    and (select private.club_role(club_id)) is not null
  );

-- storage.objects `club-media` (safe UUID parsing via private.storage_club_role)
drop policy "club_media_select_members" on storage.objects;
drop policy "club_media_insert_coaches" on storage.objects;
drop policy "club_media_update_coaches" on storage.objects;
drop policy "club_media_delete_owner" on storage.objects;

create policy "club_media_select_members" on storage.objects
  for select to authenticated
  using (
    bucket_id = 'club-media'
    and (select private.storage_club_role(name)) is not null
  );

create policy "club_media_insert_coaches" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'club-media'
    and (select private.storage_club_role(name))
      in ('club_owner', 'head_coach', 'group_coach')
  );

create policy "club_media_update_coaches" on storage.objects
  for update to authenticated
  using (
    bucket_id = 'club-media'
    and (select private.storage_club_role(name))
      in ('club_owner', 'head_coach', 'group_coach')
  )
  with check (
    bucket_id = 'club-media'
    and (select private.storage_club_role(name))
      in ('club_owner', 'head_coach', 'group_coach')
  );

create policy "club_media_delete_owner" on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'club-media'
    and (select private.storage_club_role(name)) = 'club_owner'
  );

-- ---------------------------------------------------------------------------
-- 6. Hardened SECURITY INVOKER public.sync_push_batch
--    Adds NULL-safe checks, future clock-skew bounds, partial-update notes
--    preservation, immutable first completed_at, and athlete_benchmark support.
-- ---------------------------------------------------------------------------
create or replace function public.sync_push_batch(p_operations jsonb)
returns jsonb
language plpgsql
security invoker
set search_path = ''
as $$
declare
  op jsonb;
  v_acked jsonb := '[]'::jsonb;
  v_key text;
  v_type text;
  v_payload jsonb;
  v_client_ts timestamptz;
  v_measured_ts timestamptz;
  v_max_ts timestamptz := timezone('utc', now()) + interval '5 minutes';
begin
  if jsonb_typeof(p_operations) is distinct from 'array' then
    raise exception 'p_operations must be a JSON array';
  end if;

  if jsonb_array_length(p_operations) > 50 then
    raise exception 'Maximum batch size is 50 operations';
  end if;

  for op in select * from jsonb_array_elements(p_operations)
  loop
    v_key := nullif(btrim(op->>'idempotency_key'), '');
    if v_key is null then
      raise exception 'idempotency_key is required and must be non-empty';
    end if;

    if nullif(btrim(op->>'client_updated_at'), '') is null then
      raise exception 'client_updated_at is required';
    end if;

    v_client_ts := (op->>'client_updated_at')::timestamptz;
    if v_client_ts > v_max_ts then
      raise exception 'client_updated_at cannot be more than 5 minutes in the future';
    end if;

    v_type := op->>'entity_type';
    v_payload := op->'payload';

    if jsonb_typeof(v_payload) is distinct from 'object' then
      raise exception 'payload must be a JSON object';
    end if;

    if v_type = 'workout_session' then
      insert into public.workout_sessions (
        id, club_id, group_id, athlete_id, workout_template_id, scheduled_for,
        selected_tier, started_at, completed_at, status, readiness_score,
        soreness_score, session_rpe, athlete_notes, client_updated_at, synced_at
      ) values (
        (v_payload->>'id')::uuid,
        (v_payload->>'club_id')::uuid,
        (v_payload->>'group_id')::uuid,
        (select auth.uid()),
        nullif(btrim(v_payload->>'workout_template_id'), '')::uuid,
        (v_payload->>'scheduled_for')::date,
        coalesce(v_payload->>'selected_tier', 'performance'),
        coalesce(nullif(btrim(v_payload->>'started_at'), '')::timestamptz, timezone('utc', now())),
        nullif(btrim(v_payload->>'completed_at'), '')::timestamptz,
        coalesce(v_payload->>'status', 'in_progress'),
        nullif(btrim(v_payload->>'readiness_score'), '')::smallint,
        nullif(btrim(v_payload->>'soreness_score'), '')::smallint,
        nullif(btrim(v_payload->>'session_rpe'), '')::smallint,
        coalesce(v_payload->>'athlete_notes', ''),
        v_client_ts,
        timezone('utc', now())
      )
      on conflict (id) do update
      set
        selected_tier = excluded.selected_tier,
        -- Preserve the original completion timestamp once recorded
        completed_at = coalesce(public.workout_sessions.completed_at, excluded.completed_at),
        -- Monotonic status: never regress completed/abandoned back to in_progress
        status = case
          when public.workout_sessions.status in ('completed', 'abandoned') then public.workout_sessions.status
          else excluded.status
        end,
        readiness_score = coalesce(excluded.readiness_score, public.workout_sessions.readiness_score),
        soreness_score = coalesce(excluded.soreness_score, public.workout_sessions.soreness_score),
        session_rpe = coalesce(excluded.session_rpe, public.workout_sessions.session_rpe),
        -- Preserve existing notes on partial payloads omitting athlete_notes
        athlete_notes = case
          when v_payload ? 'athlete_notes' then coalesce(v_payload->>'athlete_notes', '')
          else public.workout_sessions.athlete_notes
        end,
        client_updated_at = greatest(public.workout_sessions.client_updated_at, excluded.client_updated_at),
        synced_at = timezone('utc', now())
      where excluded.client_updated_at >= public.workout_sessions.client_updated_at;

      v_acked := v_acked || to_jsonb(v_key);

    elsif v_type = 'set_log' then
      insert into public.set_logs (
        id, club_id, workout_session_id, workout_block_id, block_item_id,
        exercise_id, set_index, result_type, metrics, is_pr,
        idempotency_key, completed_at, client_updated_at, deleted_at
      ) values (
        (v_payload->>'id')::uuid,
        (v_payload->>'club_id')::uuid,
        (v_payload->>'workout_session_id')::uuid,
        nullif(btrim(v_payload->>'workout_block_id'), '')::uuid,
        nullif(btrim(v_payload->>'block_item_id'), '')::uuid,
        (v_payload->>'exercise_id')::uuid,
        (v_payload->>'set_index')::integer,
        v_payload->>'result_type',
        v_payload->'metrics',
        coalesce((v_payload->>'is_pr')::boolean, false),
        v_key,
        coalesce(nullif(btrim(v_payload->>'completed_at'), '')::timestamptz, timezone('utc', now())),
        v_client_ts,
        nullif(btrim(v_payload->>'deleted_at'), '')::timestamptz
      )
      on conflict (idempotency_key) do update
      set
        metrics = excluded.metrics,
        is_pr = excluded.is_pr,
        deleted_at = excluded.deleted_at,
        client_updated_at = excluded.client_updated_at
      where excluded.client_updated_at >= public.set_logs.client_updated_at;

      v_acked := v_acked || to_jsonb(v_key);

    elsif v_type = 'athlete_benchmark' then
      v_measured_ts := coalesce(nullif(btrim(v_payload->>'measured_at'), '')::timestamptz, v_client_ts);
      if v_measured_ts > v_max_ts then
        raise exception 'measured_at cannot be more than 5 minutes in the future';
      end if;

      insert into public.athlete_benchmarks (
        id, club_id, athlete_id, exercise_id, metric_key, value, unit,
        measured_at, source_session_id
      ) values (
        (v_payload->>'id')::uuid,
        (v_payload->>'club_id')::uuid,
        (select auth.uid()),
        (v_payload->>'exercise_id')::uuid,
        v_payload->>'metric_key',
        (v_payload->>'value')::numeric(10,3),
        v_payload->>'unit',
        v_measured_ts,
        nullif(btrim(v_payload->>'source_session_id'), '')::uuid
      )
      on conflict (id) do update
      set
        metric_key = excluded.metric_key,
        value = excluded.value,
        unit = excluded.unit,
        measured_at = excluded.measured_at,
        source_session_id = excluded.source_session_id
      where excluded.measured_at >= public.athlete_benchmarks.measured_at;

      v_acked := v_acked || to_jsonb(v_key);

    else
      raise exception 'Unsupported sync entity_type: %', v_type;
    end if;
  end loop;

  return jsonb_build_object('acked_keys', v_acked);
end;
$$;

revoke all on function public.sync_push_batch(jsonb) from public, anon;
grant execute on function public.sync_push_batch(jsonb) to authenticated;
