-- ALTIS Explicit Least-Privilege Data API Grants (Cloud & Local Parity)
-- New Supabase Cloud projects do not auto-grant SELECT/INSERT/UPDATE/DELETE
-- on public tables/views. All 15 tables enforce RLS (TO authenticated);
-- `anon` gets zero table/view DML access.

grant usage on schema public to authenticated, service_role;

-- Defense-in-depth: all ALTIS RLS policies target `authenticated` only.
revoke all on all tables in schema public from anon;

-- Least-privilege DML for `authenticated` matching exact RLS policies
grant select, update on public.clubs to authenticated;

grant select, insert, update, delete on
  public.club_memberships,
  public.training_groups,
  public.group_memberships,
  public.exercises,
  public.programs,
  public.program_assignments,
  public.program_weeks,
  public.workout_templates,
  public.workout_blocks,
  public.block_items
to authenticated;

-- Club invites are read by admins; mutations happen strictly via Edge Functions
grant select on public.club_invites to authenticated;

grant select, insert, update on
  public.workout_sessions,
  public.set_logs,
  public.athlete_benchmarks
to authenticated;

grant select on public.group_adherence_7d to authenticated;

-- Service-role privileges required by Edge Functions (invite-member, accept-invite, publish-program-week)
grant select, insert, update, delete on
  public.clubs,
  public.club_memberships,
  public.training_groups,
  public.group_memberships,
  public.club_invites,
  public.exercises,
  public.programs,
  public.program_assignments,
  public.program_weeks,
  public.workout_templates,
  public.workout_blocks,
  public.block_items,
  public.workout_sessions,
  public.set_logs,
  public.athlete_benchmarks
to service_role;

grant select on public.group_adherence_7d to service_role;
