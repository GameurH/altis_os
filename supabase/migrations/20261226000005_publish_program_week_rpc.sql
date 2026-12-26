-- ALTIS M02 DATA-3: Atomic publish_program_week RPC & Assignment Upsert Key
-- Forward-only migration (never modify merged migrations 001..004).
-- Enforces:
--   1. UNIQUE (club_id, program_id, group_id) on program_assignments for atomic
--      idempotent multi-group publishing (dropping redundant club_program idx).
--   2. SECURITY INVOKER public.publish_program_week(...) with SET search_path = ''
--      evaluating caller RLS via auth.uid(), row-locking programs FOR UPDATE for
--      optimistic version concurrency (SQLSTATE 40001), validating schema_v = 1
--      polymorphic payloads, and enforcing non-medical coaching boundaries.

-- ---------------------------------------------------------------------------
-- 1. Unique constraint supporting atomic ON CONFLICT assignment upserts
-- ---------------------------------------------------------------------------
alter table public.program_assignments
  add constraint program_assignments_club_program_group_key
  unique (club_id, program_id, group_id);

-- Leading columns (club_id, program_id) of the unique constraint index cover
-- program_assignments_club_program_fkey; drop redundant narrower index.
drop index if exists public.program_assignments_club_program_idx;

-- ---------------------------------------------------------------------------
-- 2. Atomic SECURITY INVOKER RPC: public.publish_program_week
-- ---------------------------------------------------------------------------
create or replace function public.publish_program_week(
  p_club_id uuid,
  p_program_id uuid,
  p_program_week_id uuid,
  p_expected_version integer,
  p_group_ids uuid[],
  p_starts_on date default current_date,
  p_ends_on date default null,
  p_active_week_offset integer default 0,
  p_acknowledge_non_medical boolean default false
)
returns jsonb
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_group_ids uuid[];
  v_valid_group_count integer;
  v_program record;
  v_template_count integer;
  v_requires_non_medical boolean;
  v_effective_ack boolean;
  v_new_version integer;
  v_published_at timestamptz;
begin
  -- 1. Strict RBAC: club_owner or head_coach only (derived from auth.uid())
  if p_club_id is null or not private.is_club_admin_or_head_coach(p_club_id) then
    raise exception 'Only club_owner or head_coach may publish program weeks'
      using errcode = '42501';
  end if;

  -- 2. Validate required parameters and date range
  if p_program_id is null or p_program_week_id is null then
    raise exception 'program_id and program_week_id are required'
      using errcode = '22023';
  end if;

  if p_expected_version is null or p_expected_version < 1 then
    raise exception 'expected_version must be an integer >= 1'
      using errcode = '22023';
  end if;

  if p_starts_on is null or (p_ends_on is not null and p_ends_on < p_starts_on) then
    raise exception 'starts_on is required and ends_on must be on or after starts_on'
      using errcode = '22023';
  end if;

  if p_group_ids is null or coalesce(array_length(p_group_ids, 1), 0) = 0 then
    raise exception 'At least one target training group_id is required'
      using errcode = '22023';
  end if;

  if exists (select 1 from unnest(p_group_ids) as g where g is null) then
    raise exception 'group_ids must not contain null entries'
      using errcode = '22023';
  end if;

  select array_agg(distinct gid order by gid)
  into v_group_ids
  from unnest(p_group_ids) as gid;

  -- 3. Lock program row FOR UPDATE to serialize concurrent publishes
  select
    p.id,
    p.category,
    p.version,
    p.status,
    p.requires_non_medical_ack
  into v_program
  from public.programs p
  where p.id = p_program_id
    and p.club_id = p_club_id
  for update;

  if not found then
    raise exception 'Program % not found in club %', p_program_id, p_club_id
      using errcode = 'P0002';
  end if;

  if v_program.status = 'archived' then
    raise exception 'Archived programs cannot be published'
      using errcode = '22023';
  end if;

  -- 4. Optimistic concurrency version check
  if v_program.version <> p_expected_version then
    raise exception 'Version conflict: expected %, current %',
      p_expected_version, v_program.version
      using errcode = '40001';
  end if;

  -- 5. Verify program week belongs to this club and program
  if not exists (
    select 1
    from public.program_weeks pw
    where pw.id = p_program_week_id
      and pw.club_id = p_club_id
      and pw.program_id = p_program_id
  ) then
    raise exception 'Program week % not found for program % in club %',
      p_program_week_id, p_program_id, p_club_id
      using errcode = 'P0002';
  end if;

  -- 6. Ensure every target group is active (non-archived) inside this club
  select count(*)::integer
  into v_valid_group_count
  from public.training_groups tg
  where tg.club_id = p_club_id
    and tg.is_archived = false
    and tg.id = any(v_group_ids);

  if v_valid_group_count <> array_length(v_group_ids, 1) then
    raise exception 'One or more target training groups are archived or outside club %',
      p_club_id
      using errcode = '22023';
  end if;

  -- 7. Validate polymorphic templates, blocks, items, and schema_v = 1 contracts
  select count(*)::integer
  into v_template_count
  from public.workout_templates wt
  where wt.club_id = p_club_id
    and wt.program_week_id = p_program_week_id;

  if v_template_count = 0 then
    raise exception 'Cannot publish an empty program week (no workout_templates)'
      using errcode = '22023';
  end if;

  if exists (
    select 1
    from public.workout_templates wt
    where wt.club_id = p_club_id
      and wt.program_week_id = p_program_week_id
      and not exists (
        select 1
        from public.workout_blocks wb
        where wb.club_id = p_club_id
          and wb.workout_template_id = wt.id
      )
  ) then
    raise exception 'Every workout_template in the week must contain at least one workout_block'
      using errcode = '22023';
  end if;

  if exists (
    select 1
    from public.workout_blocks wb
    join public.workout_templates wt
      on wt.id = wb.workout_template_id
      and wt.club_id = wb.club_id
    where wt.club_id = p_club_id
      and wt.program_week_id = p_program_week_id
      and not exists (
        select 1
        from public.block_items bi
        where bi.club_id = p_club_id
          and bi.workout_block_id = wb.id
      )
  ) then
    raise exception 'Every workout_block in the week must contain at least one block_item'
      using errcode = '22023';
  end if;

  -- Validate timer_config and scaling_overrides schema_v = 1 on every block
  if exists (
    select 1
    from public.workout_blocks wb
    join public.workout_templates wt
      on wt.id = wb.workout_template_id
      and wt.club_id = wb.club_id
    where wt.club_id = p_club_id
      and wt.program_week_id = p_program_week_id
      and (
        (
          wb.timer_config is not null
          and (
            jsonb_typeof(wb.timer_config) is distinct from 'object'
            or (wb.timer_config->'schema_v') is distinct from '1'::jsonb
          )
        )
        or jsonb_typeof(wb.scaling_overrides) is distinct from 'object'
        or exists (
          select 1
          from jsonb_each(wb.scaling_overrides) as ov(tier_key, override_val)
          where ov.tier_key not in ('rx', 'performance', 'foundations')
            or jsonb_typeof(ov.override_val) is distinct from 'object'
            or (ov.override_val->'schema_v') is distinct from '1'::jsonb
            or (
              ov.override_val ? 'timer_config'
              and (ov.override_val->'timer_config') is not null
              and jsonb_typeof(ov.override_val->'timer_config') is not null
              and (ov.override_val->'timer_config') <> 'null'::jsonb
              and (
                jsonb_typeof(ov.override_val->'timer_config') is distinct from 'object'
                or (ov.override_val->'timer_config'->'schema_v') is distinct from '1'::jsonb
              )
            )
        )
      )
  ) then
    raise exception 'All workout_blocks timer_config and scaling_overrides entries must carry schema_v = 1'
      using errcode = '22023';
  end if;

  -- Validate prescription and scaling_variants schema_v = 1 on every block item
  if exists (
    select 1
    from public.block_items bi
    join public.workout_blocks wb
      on wb.id = bi.workout_block_id
      and wb.club_id = bi.club_id
    join public.workout_templates wt
      on wt.id = wb.workout_template_id
      and wt.club_id = wb.club_id
    where wt.club_id = p_club_id
      and wt.program_week_id = p_program_week_id
      and (
        jsonb_typeof(bi.prescription) is distinct from 'object'
        or (bi.prescription->'schema_v') is distinct from '1'::jsonb
        or jsonb_typeof(bi.scaling_variants) is distinct from 'object'
        or exists (
          select 1
          from jsonb_each(bi.scaling_variants) as sv(tier_key, variant_val)
          where sv.tier_key not in ('rx', 'performance', 'foundations')
            or jsonb_typeof(sv.variant_val) is distinct from 'object'
            or (sv.variant_val->'schema_v') is distinct from '1'::jsonb
        )
      )
  ) then
    raise exception 'All block_items prescription and scaling_variants entries must carry schema_v = 1'
      using errcode = '22023';
  end if;

  -- 8. Non-medical coaching boundary check (category, mobility_flow, hold_breath, or scaled hold_breath)
  v_requires_non_medical := (
    v_program.category = 'mobility_recovery'
    or exists (
      select 1
      from public.workout_blocks wb
      join public.workout_templates wt
        on wt.id = wb.workout_template_id
        and wt.club_id = wb.club_id
      where wt.club_id = p_club_id
        and wt.program_week_id = p_program_week_id
        and wb.block_type = 'mobility_flow'
    )
    or exists (
      select 1
      from public.block_items bi
      join public.workout_blocks wb
        on wb.id = bi.workout_block_id
        and wb.club_id = bi.club_id
      join public.workout_templates wt
        on wt.id = wb.workout_template_id
        and wt.club_id = wb.club_id
      where wt.club_id = p_club_id
        and wt.program_week_id = p_program_week_id
        and (
          bi.prescription_type = 'hold_breath'
          or exists (
            select 1
            from jsonb_each(bi.scaling_variants) as sv(tier_key, variant_val)
            where (sv.variant_val->>'prescription_type') = 'hold_breath'
          )
        )
    )
  );

  if v_requires_non_medical
    and not (v_program.requires_non_medical_ack or coalesce(p_acknowledge_non_medical, false)) then
    raise exception 'Non-medical coaching boundary acknowledgement is required before publishing mobility/recovery content'
      using errcode = '22023';
  end if;

  -- 9. Atomic publish mutations (bumps program & template versions + watermarks)
  v_published_at := timezone('utc', now());
  v_new_version := v_program.version + 1;
  v_effective_ack := (v_program.requires_non_medical_ack or v_requires_non_medical);

  update public.programs
  set
    status = 'published',
    version = v_new_version,
    requires_non_medical_ack = v_effective_ack,
    updated_at = v_published_at
  where id = p_program_id
    and club_id = p_club_id;

  update public.workout_templates
  set
    version = version + 1,
    updated_at = v_published_at
  where club_id = p_club_id
    and program_week_id = p_program_week_id;

  insert into public.program_assignments (
    club_id,
    program_id,
    group_id,
    starts_on,
    ends_on,
    active_week_offset
  )
  select
    p_club_id,
    p_program_id,
    gid,
    p_starts_on,
    p_ends_on,
    coalesce(p_active_week_offset, 0)
  from unnest(v_group_ids) as gid
  on conflict (club_id, program_id, group_id) do update
  set
    starts_on = excluded.starts_on,
    ends_on = excluded.ends_on,
    active_week_offset = excluded.active_week_offset,
    updated_at = v_published_at;

  return jsonb_build_object(
    'program_id', p_program_id,
    'program_week_id', p_program_week_id,
    'club_id', p_club_id,
    'status', 'published',
    'version', v_new_version,
    'requires_non_medical_ack', v_effective_ack,
    'published_template_count', v_template_count,
    'assigned_group_ids', to_jsonb(v_group_ids),
    'published_at', v_published_at
  );
end;
$$;

revoke all on function public.publish_program_week(
  uuid, uuid, uuid, integer, uuid[], date, date, integer, boolean
) from public, anon;

grant execute on function public.publish_program_week(
  uuid, uuid, uuid, integer, uuid[], date, date, integer, boolean
) to authenticated;
