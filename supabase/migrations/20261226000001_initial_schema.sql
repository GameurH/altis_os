-- ALTIS M01 Initial Schema: Multi-Tenant Clubs, Training Groups, Polymorphic Workout Engine & Offline Execution
-- Follows Supabase Postgres Best Practices:
--   - UUIDv7 client-generated PKs (time-ordered) with gen_random_uuid() fallback
--   - text over varchar(n), timestamptz over timestamp, numeric for exact loads/paces
--   - Denormalized club_id + explicit B-tree indexes on every FK and RLS predicate column

create extension if not exists pgcrypto;

-- ---------------------------------------------------------------------------
-- Helper trigger for automatic updated_at maintenance
-- ---------------------------------------------------------------------------
create or replace function public.touch_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := timezone('utc', now());
  return new;
end;
$$;

-- ---------------------------------------------------------------------------
-- 1. Club Tenancy & Role-Based Memberships
-- ---------------------------------------------------------------------------
create table public.clubs (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique,
  name text not null,
  discipline_profile text not null default 'multi_discipline_sc_hybrid',
  default_unit text not null default 'kg' check (default_unit in ('kg', 'lb')),
  settings jsonb not null default '{"schema_v": 1, "rounding_kg": 2.5, "rounding_lb": 5.0}'::jsonb,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now()),
  constraint clubs_settings_schema_v check (settings ? 'schema_v')
);

create table public.club_memberships (
  id uuid primary key default gen_random_uuid(),
  club_id uuid not null references public.clubs(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null check (role in ('club_owner', 'head_coach', 'group_coach', 'athlete')),
  status text not null default 'active' check (status in ('active', 'suspended')),
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now()),
  unique (club_id, user_id)
);

create index club_memberships_club_id_idx on public.club_memberships (club_id);
create index club_memberships_user_club_role_idx on public.club_memberships (user_id, club_id, role) where status = 'active';

create table public.training_groups (
  id uuid primary key default gen_random_uuid(),
  club_id uuid not null references public.clubs(id) on delete cascade,
  name text not null,
  discipline_tag text not null default 'hybrid',
  tier_schema jsonb not null default '{"schema_v": 1, "tiers": ["rx", "performance", "foundations"]}'::jsonb,
  is_archived boolean not null default false,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now()),
  constraint training_groups_tier_schema_v check (tier_schema ? 'schema_v')
);

create index training_groups_club_archived_idx on public.training_groups (club_id, is_archived);

create table public.group_memberships (
  id uuid primary key default gen_random_uuid(),
  club_id uuid not null references public.clubs(id) on delete cascade,
  group_id uuid not null references public.training_groups(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  group_role text not null check (group_role in ('coach', 'athlete')),
  assigned_tier text not null default 'performance' check (assigned_tier in ('rx', 'performance', 'foundations')),
  joined_at timestamptz not null default timezone('utc', now()),
  unique (group_id, user_id)
);

create index group_memberships_club_group_idx on public.group_memberships (club_id, group_id);
create index group_memberships_user_group_idx on public.group_memberships (user_id, group_id, group_role);

create table public.club_invites (
  id uuid primary key default gen_random_uuid(),
  club_id uuid not null references public.clubs(id) on delete cascade,
  group_id uuid references public.training_groups(id) on delete set null,
  email text not null,
  role text not null check (role in ('head_coach', 'group_coach', 'athlete')),
  token_hash text not null unique,
  invited_by uuid not null references auth.users(id) on delete restrict,
  expires_at timestamptz not null,
  accepted_at timestamptz,
  created_at timestamptz not null default timezone('utc', now())
);

create index club_invites_club_active_idx on public.club_invites (club_id, expires_at) where accepted_at is null;
create index club_invites_group_id_idx on public.club_invites (group_id);
create index club_invites_invited_by_idx on public.club_invites (invited_by);

-- ---------------------------------------------------------------------------
-- 2. Exercise & Cue Library (Global Read-Only Seeds + Club-Owned Extensions)
-- ---------------------------------------------------------------------------
create table public.exercises (
  id uuid primary key default gen_random_uuid(),
  club_id uuid references public.clubs(id) on delete cascade,
  name text not null,
  movement_pattern text not null,
  equipment text[] not null default '{}',
  cues jsonb not null default '{"schema_v": 1, "bullets": []}'::jsonb,
  media_object_path text,
  is_recovery_movement boolean not null default false,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now()),
  constraint exercises_cues_schema_v check (cues ? 'schema_v')
);

create index exercises_club_id_idx on public.exercises (club_id);
create index exercises_equipment_gin_idx on public.exercises using gin (equipment);

-- ---------------------------------------------------------------------------
-- 3. Multi-Category Programs & Polymorphic Workout Engine
-- ---------------------------------------------------------------------------
create table public.programs (
  id uuid primary key default gen_random_uuid(),
  club_id uuid not null references public.clubs(id) on delete cascade,
  category text not null check (
    category in (
      'strength_hypertrophy',
      'conditioning_hiit',
      'sport_skill',
      'mobility_recovery',
      'periodized_hybrid'
    )
  ),
  title text not null,
  description text not null default '',
  requires_non_medical_ack boolean not null default false,
  version integer not null default 1 check (version >= 1),
  status text not null default 'draft' check (status in ('draft', 'published', 'archived')),
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now()),
  constraint programs_recovery_requires_ack check (
    category <> 'mobility_recovery' or requires_non_medical_ack = true
  )
);

create index programs_club_status_cat_idx on public.programs (club_id, status, category);

create table public.program_assignments (
  id uuid primary key default gen_random_uuid(),
  club_id uuid not null references public.clubs(id) on delete cascade,
  program_id uuid not null references public.programs(id) on delete cascade,
  group_id uuid not null references public.training_groups(id) on delete cascade,
  starts_on date not null,
  ends_on date,
  active_week_offset integer not null default 0,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now())
);

create index program_assignments_club_idx on public.program_assignments (club_id);
create index program_assignments_program_idx on public.program_assignments (program_id);
create index program_assignments_group_start_idx on public.program_assignments (group_id, starts_on desc);

create table public.program_weeks (
  id uuid primary key default gen_random_uuid(),
  club_id uuid not null references public.clubs(id) on delete cascade,
  program_id uuid not null references public.programs(id) on delete cascade,
  week_number integer not null check (week_number >= 1),
  phase_label text not null default 'Accumulation',
  deload_factor numeric(4,2) not null default 1.00 check (deload_factor > 0 and deload_factor <= 1.50),
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now()),
  unique (program_id, week_number)
);

create index program_weeks_club_idx on public.program_weeks (club_id);

create table public.workout_templates (
  id uuid primary key default gen_random_uuid(),
  club_id uuid not null references public.clubs(id) on delete cascade,
  program_week_id uuid not null references public.program_weeks(id) on delete cascade,
  day_of_week integer not null check (day_of_week between 1 and 7),
  title text not null,
  estimated_minutes integer not null default 60 check (estimated_minutes > 0),
  coach_brief text not null default '',
  version integer not null default 1 check (version >= 1),
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now())
);

create index workout_templates_club_updated_idx on public.workout_templates (club_id, updated_at desc);
create index workout_templates_week_day_idx on public.workout_templates (program_week_id, day_of_week);

create table public.workout_blocks (
  id uuid primary key default gen_random_uuid(),
  club_id uuid not null references public.clubs(id) on delete cascade,
  workout_template_id uuid not null references public.workout_templates(id) on delete cascade,
  position integer not null check (position >= 0),
  block_type text not null check (
    block_type in (
      'straight_sets',
      'superset',
      'circuit',
      'emom',
      'amrap',
      'for_time',
      'interval',
      'skill_drill',
      'mobility_flow',
      'benchmark_test'
    )
  ),
  title text not null,
  timer_config jsonb,
  scaling_overrides jsonb not null default '{}'::jsonb,
  notes text not null default '',
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now()),
  constraint workout_blocks_timer_schema_v check (timer_config is null or timer_config ? 'schema_v')
);

create index workout_blocks_club_idx on public.workout_blocks (club_id);
create index workout_blocks_template_pos_idx on public.workout_blocks (workout_template_id, position);

create table public.block_items (
  id uuid primary key default gen_random_uuid(),
  club_id uuid not null references public.clubs(id) on delete cascade,
  workout_block_id uuid not null references public.workout_blocks(id) on delete cascade,
  exercise_id uuid not null references public.exercises(id) on delete restrict,
  position integer not null check (position >= 0),
  prescription_type text not null check (
    prescription_type in (
      'load_reps',
      'pct_1rm',
      'rpe_rir',
      'time_interval',
      'distance_pace',
      'hold_breath',
      'drill_quality'
    )
  ),
  prescription jsonb not null,
  scaling_variants jsonb not null default '{}'::jsonb,
  rest_seconds integer check (rest_seconds is null or rest_seconds >= 0),
  tempo text,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now()),
  constraint block_items_prescription_schema_v check (prescription ? 'schema_v')
);

create index block_items_club_idx on public.block_items (club_id);
create index block_items_block_pos_idx on public.block_items (workout_block_id, position);
create index block_items_exercise_idx on public.block_items (exercise_id);

-- ---------------------------------------------------------------------------
-- 4. Offline-First Athlete Execution & Readiness Logs
-- ---------------------------------------------------------------------------
create table public.workout_sessions (
  id uuid primary key,
  club_id uuid not null references public.clubs(id) on delete cascade,
  group_id uuid not null references public.training_groups(id) on delete restrict,
  athlete_id uuid not null references auth.users(id) on delete cascade,
  workout_template_id uuid references public.workout_templates(id) on delete set null,
  scheduled_for date not null,
  selected_tier text not null default 'performance' check (selected_tier in ('rx', 'performance', 'foundations')),
  started_at timestamptz not null default timezone('utc', now()),
  completed_at timestamptz,
  status text not null default 'in_progress' check (status in ('in_progress', 'completed', 'abandoned')),
  readiness_score smallint check (readiness_score is null or readiness_score between 1 and 5),
  soreness_score smallint check (soreness_score is null or soreness_score between 1 and 5),
  session_rpe smallint check (session_rpe is null or session_rpe between 1 and 10),
  athlete_notes text not null default '',
  client_updated_at timestamptz not null default timezone('utc', now()),
  synced_at timestamptz not null default timezone('utc', now()),
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now())
);

create index workout_sessions_club_group_date_idx on public.workout_sessions (club_id, group_id, scheduled_for desc);
create index workout_sessions_athlete_date_idx on public.workout_sessions (athlete_id, scheduled_for desc);
create index workout_sessions_template_idx on public.workout_sessions (workout_template_id);

create table public.set_logs (
  id uuid primary key,
  club_id uuid not null references public.clubs(id) on delete cascade,
  workout_session_id uuid not null references public.workout_sessions(id) on delete cascade,
  workout_block_id uuid references public.workout_blocks(id) on delete set null,
  block_item_id uuid references public.block_items(id) on delete set null,
  exercise_id uuid not null references public.exercises(id) on delete restrict,
  set_index integer not null check (set_index >= 1),
  result_type text not null check (
    result_type in (
      'strength_set',
      'conditioning_round',
      'distance_split',
      'skill_drill',
      'mobility_hold'
    )
  ),
  metrics jsonb not null,
  is_pr boolean not null default false,
  idempotency_key text not null unique,
  completed_at timestamptz not null default timezone('utc', now()),
  client_updated_at timestamptz not null default timezone('utc', now()),
  deleted_at timestamptz,
  constraint set_logs_metrics_schema_v check (metrics ? 'schema_v')
);

create index set_logs_club_idx on public.set_logs (club_id);
create index set_logs_session_idx on public.set_logs (workout_session_id, set_index) where deleted_at is null;
create index set_logs_block_idx on public.set_logs (workout_block_id);
create index set_logs_item_idx on public.set_logs (block_item_id);
create index set_logs_exercise_idx on public.set_logs (exercise_id);

create table public.athlete_benchmarks (
  id uuid primary key default gen_random_uuid(),
  club_id uuid not null references public.clubs(id) on delete cascade,
  athlete_id uuid not null references auth.users(id) on delete cascade,
  exercise_id uuid not null references public.exercises(id) on delete restrict,
  metric_key text not null,
  value numeric(10,3) not null check (value > 0),
  unit text not null,
  measured_at timestamptz not null default timezone('utc', now()),
  source_session_id uuid references public.workout_sessions(id) on delete set null
);

create index athlete_benchmarks_club_idx on public.athlete_benchmarks (club_id);
create index athlete_benchmarks_lookup_idx on public.athlete_benchmarks (athlete_id, exercise_id, metric_key, measured_at desc);
create index athlete_benchmarks_source_idx on public.athlete_benchmarks (source_session_id);

-- ---------------------------------------------------------------------------
-- Attach updated_at triggers
-- ---------------------------------------------------------------------------
do $$
declare
  tbl text;
begin
  foreach tbl in array array[
    'clubs', 'club_memberships', 'training_groups', 'exercises', 'programs',
    'program_assignments', 'program_weeks', 'workout_templates', 'workout_blocks',
    'block_items', 'workout_sessions'
  ] loop
    execute format(
      'create trigger %I_touch_updated_at before update on public.%I for each row execute function public.touch_updated_at();',
      tbl, tbl
    );
  end loop;
end;
$$;
