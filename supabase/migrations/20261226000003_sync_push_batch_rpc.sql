-- ALTIS M01 Idempotent Offline Sync Batch RPC (SECURITY INVOKER — preserves all RLS policies)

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
begin
  if jsonb_typeof(p_operations) <> 'array' then
    raise exception 'p_operations must be a JSON array';
  end if;

  if jsonb_array_length(p_operations) > 50 then
    raise exception 'Maximum batch size is 50 operations';
  end if;

  for op in select * from jsonb_array_elements(p_operations)
  loop
    v_key := op->>'idempotency_key';
    v_type := op->>'entity_type';
    v_payload := op->'payload';
    v_client_ts := (op->>'client_updated_at')::timestamptz;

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
        nullif(v_payload->>'workout_template_id', '')::uuid,
        (v_payload->>'scheduled_for')::date,
        coalesce(v_payload->>'selected_tier', 'performance'),
        coalesce((v_payload->>'started_at')::timestamptz, timezone('utc', now())),
        nullif(v_payload->>'completed_at', '')::timestamptz,
        coalesce(v_payload->>'status', 'in_progress'),
        nullif(v_payload->>'readiness_score', '')::smallint,
        nullif(v_payload->>'soreness_score', '')::smallint,
        nullif(v_payload->>'session_rpe', '')::smallint,
        coalesce(v_payload->>'athlete_notes', ''),
        v_client_ts,
        timezone('utc', now())
      )
      on conflict (id) do update
      set
        selected_tier = excluded.selected_tier,
        completed_at = coalesce(excluded.completed_at, public.workout_sessions.completed_at),
        -- Monotonic status: never regress completed/abandoned back to in_progress
        status = case
          when public.workout_sessions.status in ('completed', 'abandoned') then public.workout_sessions.status
          else excluded.status
        end,
        readiness_score = coalesce(excluded.readiness_score, public.workout_sessions.readiness_score),
        soreness_score = coalesce(excluded.soreness_score, public.workout_sessions.soreness_score),
        session_rpe = coalesce(excluded.session_rpe, public.workout_sessions.session_rpe),
        athlete_notes = excluded.athlete_notes,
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
        nullif(v_payload->>'workout_block_id', '')::uuid,
        nullif(v_payload->>'block_item_id', '')::uuid,
        (v_payload->>'exercise_id')::uuid,
        (v_payload->>'set_index')::integer,
        v_payload->>'result_type',
        v_payload->'metrics',
        coalesce((v_payload->>'is_pr')::boolean, false),
        v_key,
        coalesce((v_payload->>'completed_at')::timestamptz, timezone('utc', now())),
        v_client_ts,
        nullif(v_payload->>'deleted_at', '')::timestamptz
      )
      on conflict (idempotency_key) do update
      set
        metrics = excluded.metrics,
        is_pr = excluded.is_pr,
        deleted_at = excluded.deleted_at,
        client_updated_at = excluded.client_updated_at
      where excluded.client_updated_at >= public.set_logs.client_updated_at;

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
