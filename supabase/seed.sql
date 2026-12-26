-- Deterministic Multi-Discipline S&C / Hybrid Athletic Club Demo Fixture (M01)
-- Club: Apex Hybrid Athletic Club | Groups: Competition Squad, Foundations Strength, Metabolic Engine

insert into public.clubs (id, slug, name, discipline_profile, default_unit)
values (
  '01940000-0000-7000-8000-000000000001',
  'apex-hybrid',
  'Apex Hybrid Athletic Club',
  'multi_discipline_sc_hybrid',
  'kg'
)
on conflict (id) do nothing;

insert into public.training_groups (id, club_id, name, discipline_tag)
values
  ('01940000-0000-7000-8000-000000000101', '01940000-0000-7000-8000-000000000001', 'Competition Squad', 'hybrid_competition'),
  ('01940000-0000-7000-8000-000000000102', '01940000-0000-7000-8000-000000000001', 'Foundations Strength', 'strength_hypertrophy'),
  ('01940000-0000-7000-8000-000000000103', '01940000-0000-7000-8000-000000000001', 'Metabolic Engine', 'conditioning_hiit')
on conflict (id) do nothing;

-- Global seed exercises spanning Strength, Conditioning, Sport Skill & Mobility
insert into public.exercises (id, club_id, name, movement_pattern, equipment, cues, is_recovery_movement)
values
  (
    '01940000-0000-7000-8000-000000001001',
    null,
    'Back Squat',
    'knee_dominant',
    array['barbell', 'rack'],
    '{"schema_v": 1, "bullets": ["Brace ribcage down", "Drive knees over mid-foot", "Accelerate out of bottom"]}'::jsonb,
    false
  ),
  (
    '01940000-0000-7000-8000-000000001002',
    null,
    'Concept2 Row',
    'erg_conditioning',
    array['rower'],
    '{"schema_v": 1, "bullets": ["Legs-body-arms sequence", "Keep damper 4-6", "Relax recovery phase"]}'::jsonb,
    false
  ),
  (
    '01940000-0000-7000-8000-000000001003',
    null,
    '10m Falling Start Sprint',
    'acceleration',
    array['turf'],
    '{"schema_v": 1, "bullets": ["Aggressive 45-degree shin angle", "Punch arms cheek to hip", "Full rest between reps"]}'::jsonb,
    false
  ),
  (
    '01940000-0000-7000-8000-000000001004',
    null,
    '90/90 Hip Switch & Thoracic Open',
    'mobility_flow',
    array['mat'],
    '{"schema_v": 1, "bullets": ["Slow 4-2-6 nasal exhale", "Stay strictly in pain-free range"]}'::jsonb,
    true
  )
on conflict (id) do nothing;

-- Sample Multi-Category Hybrid Program (published) with Polymorphic Blocks
insert into public.programs (id, club_id, category, title, description, requires_non_medical_ack, status)
values
  (
    '01940000-0000-7000-8000-000000002001',
    '01940000-0000-7000-8000-000000000001',
    'periodized_hybrid',
    '6-Week Strength + Engine Base',
    'Concurrent lower/upper strength wave paired with aerobic EMOM and mobility cooldown.',
    true,
    'published'
  ),
  (
    '01940000-0000-7000-8000-000000002002',
    '01940000-0000-7000-8000-000000000001',
    'mobility_recovery',
    'Post-Session Joint Prep & Down-Regulation',
    'General athletic mobility & recovery coaching (non-medical).',
    true,
    'published'
  )
on conflict (id) do nothing;

insert into public.program_weeks (id, club_id, program_id, week_number, phase_label, deload_factor)
values (
  '01940000-0000-7000-8000-000000002101',
  '01940000-0000-7000-8000-000000000001',
  '01940000-0000-7000-8000-000000002001',
  1,
  'Accumulation W1',
  1.00
)
on conflict (id) do nothing;

insert into public.workout_templates (id, club_id, program_week_id, day_of_week, title, estimated_minutes, coach_brief)
values (
  '01940000-0000-7000-8000-000000002201',
  '01940000-0000-7000-8000-000000000001',
  '01940000-0000-7000-8000-000000002101',
  1,
  'Lower Strength + 12-Min Row EMOM',
  55,
  'Hit crisp bar speed on Back Squat before pacing the EMOM at 80% sustainable output.'
)
on conflict (id) do nothing;

insert into public.workout_blocks (id, club_id, workout_template_id, position, block_type, title, timer_config)
values
  (
    '01940000-0000-7000-8000-000000002301',
    '01940000-0000-7000-8000-000000000001',
    '01940000-0000-7000-8000-000000002201',
    0,
    'straight_sets',
    'A. Primary Lower Strength',
    '{"schema_v": 1, "mode": "rest_countdown", "rest_sec": 150}'::jsonb
  ),
  (
    '01940000-0000-7000-8000-000000002302',
    '01940000-0000-7000-8000-000000000001',
    '01940000-0000-7000-8000-000000002201',
    1,
    'emom',
    'B. Aerobic Power EMOM 12',
    '{"schema_v": 1, "mode": "emom", "interval_sec": 60, "rounds": 12}'::jsonb
  ),
  (
    '01940000-0000-7000-8000-000000002303',
    '01940000-0000-7000-8000-000000000001',
    '01940000-0000-7000-8000-000000002201',
    2,
    'mobility_flow',
    'C. Hip & T-Spine Down-Regulation',
    null
  )
on conflict (id) do nothing;

insert into public.block_items (id, club_id, workout_block_id, exercise_id, position, prescription_type, prescription, scaling_variants, rest_seconds, tempo)
values
  (
    '01940000-0000-7000-8000-000000002401',
    '01940000-0000-7000-8000-000000000001',
    '01940000-0000-7000-8000-000000002301',
    '01940000-0000-7000-8000-000000001001',
    0,
    'pct_1rm',
    '{"schema_v": 1, "sets": 4, "reps_min": 5, "reps_max": 5, "pct_1rm": 0.80, "target_rpe": 8.0}'::jsonb,
    '{"foundations": {"schema_v": 1, "prescription_type": "rpe_rir", "sets": 3, "reps_min": 8, "reps_max": 8, "target_rpe": 7.0}}'::jsonb,
    150,
    '31X0'
  ),
  (
    '01940000-0000-7000-8000-000000002402',
    '01940000-0000-7000-8000-000000000001',
    '01940000-0000-7000-8000-000000002302',
    '01940000-0000-7000-8000-000000001002',
    0,
    'time_interval',
    '{"schema_v": 1, "rounds": 12, "work_sec": 45, "rest_sec": 15, "target_calories": 15}'::jsonb,
    '{"foundations": {"schema_v": 1, "rounds": 10, "work_sec": 40, "rest_sec": 20, "target_calories": 10}}'::jsonb,
    15,
    null
  ),
  (
    '01940000-0000-7000-8000-000000002403',
    '01940000-0000-7000-8000-000000000001',
    '01940000-0000-7000-8000-000000002303',
    '01940000-0000-7000-8000-000000001004',
    0,
    'hold_breath',
    '{"schema_v": 1, "sets": 2, "hold_sec": 60, "unilateral": true, "breath_cadence": "4-2-6"}'::jsonb,
    '{}'::jsonb,
    0,
    null
  )
on conflict (id) do nothing;

-- Assign published hybrid program to all 3 Apex Hybrid Athletic Club groups
insert into public.program_assignments (id, club_id, program_id, group_id, starts_on, active_week_offset)
values
  (
    '01940000-0000-7000-8000-000000002051',
    '01940000-0000-7000-8000-000000000001',
    '01940000-0000-7000-8000-000000002001',
    '01940000-0000-7000-8000-000000000101',
    date '2026-12-26',
    0
  ),
  (
    '01940000-0000-7000-8000-000000002052',
    '01940000-0000-7000-8000-000000000001',
    '01940000-0000-7000-8000-000000002001',
    '01940000-0000-7000-8000-000000000102',
    date '2026-12-26',
    0
  ),
  (
    '01940000-0000-7000-8000-000000002053',
    '01940000-0000-7000-8000-000000000001',
    '01940000-0000-7000-8000-000000002001',
    '01940000-0000-7000-8000-000000000103',
    date '2026-12-26',
    0
  )
on conflict (id) do nothing;
