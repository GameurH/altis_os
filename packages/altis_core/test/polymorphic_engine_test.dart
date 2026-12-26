import 'package:altis_core/altis_core.dart';
import 'package:test/test.dart';

void main() {
  group('Domain enums & Result types', () {
    test('wire codecs round-trip and reject unknown values', () {
      for (final r in ClubRole.values) {
        expect(ClubRole.fromWire(r.wireValue), r);
      }
      expect(() => ClubRole.fromWire('invalid'), throwsFormatException);

      for (final g in GroupRole.values) {
        expect(GroupRole.fromWire(g.wireValue), g);
      }
      expect(() => GroupRole.fromWire('invalid'), throwsFormatException);

      for (final c in ProgramCategory.values) {
        expect(ProgramCategory.fromWire(c.wireValue), c);
      }
      expect(() => ProgramCategory.fromWire('invalid'), throwsFormatException);

      for (final b in BlockType.values) {
        expect(BlockType.fromWire(b.wireValue), b);
      }
      expect(() => BlockType.fromWire('invalid'), throwsFormatException);

      for (final p in PrescriptionType.values) {
        expect(PrescriptionType.fromWire(p.wireValue), p);
      }
      expect(() => PrescriptionType.fromWire('invalid'), throwsFormatException);

      for (final s in SessionStatus.values) {
        expect(SessionStatus.fromWire(s.wireValue), s);
      }
      expect(() => SessionStatus.fromWire('invalid'), throwsFormatException);

      for (final t in ScalingTier.values) {
        expect(ScalingTier.fromWire(t.wireValue), t);
      }
      expect(() => ScalingTier.fromWire('invalid'), throwsFormatException);
    });

    test('Result.fold handles Ok and all AltisFailure variants', () {
      const ok = Ok<int>(42);
      expect(ok.fold(onOk: (v) => v + 1, onErr: (_) => -1), 43);

      const failures = <AltisFailure>[
        ValidationFailure('bad input', code: 'VAL_1'),
        AuthorizationFailure('denied', code: 'AUTH_1'),
        ConflictFailure('version mismatch', code: 'CONF_1'),
        SyncFailure('timeout', code: 'SYNC_1', isRetryable: true),
      ];
      for (final f in failures) {
        final err = Err<int>(f);
        expect(
          err.fold(onOk: (_) => '', onErr: (e) => '${e.code}:${e.message}'),
          '${f.code}:${f.message}',
        );
      }
    });
  });

  group('Exhaustive Prescription, MetricResult & BlockTimerConfig codecs', () {
    test('round-trips all 7 Prescription types and rejects bad inputs', () {
      const cases = <Prescription>[
        LoadRepsPrescription(
          sets: 3,
          repsMin: 8,
          repsMax: 10,
          targetLoad: 185,
          unit: WeightUnit.lb,
        ),
        Pct1RmPrescription(
          sets: 4,
          repsMin: 5,
          repsMax: 5,
          pct1rm: 0.80,
          targetRpe: 8.0,
        ),
        RpeRirPrescription(
          sets: 3,
          repsMin: 8,
          repsMax: 10,
          targetRpe: 7.5,
          targetRir: 2,
        ),
        TimeIntervalPrescription(
          rounds: 12,
          workSeconds: 45,
          restSeconds: 15,
          targetCalories: 15,
          targetWatts: 260,
        ),
        DistancePacePrescription(
          intervals: 6,
          distanceMeters: 500,
          targetPaceSecPer500m: 108.5,
        ),
        HoldBreathPrescription(
          sets: 2,
          holdSeconds: 60,
          unilateral: true,
          breathCadence: '4-2-6',
        ),
        DrillQualityPrescription(
          sets: 5,
          attemptsPerSet: 3,
          focusCue: 'Aggressive shin angle',
        ),
      ];

      for (final rx in cases) {
        final encoded = rx.toJson();
        final decoded = Prescription.fromJson(rx.type, encoded);
        expect(decoded.type, rx.type);
        expect(decoded.toJson(), equals(encoded));
      }

      // Reject bad schema_v, invalid unit strings, float truncation, bad optional types, unknown keys, and range bounds
      expect(
        () => Prescription.fromJson(PrescriptionType.loadReps, const {
          'schema_v': 2,
          'sets': 3,
          'reps_min': 8,
          'reps_max': 10,
        }),
        throwsFormatException,
      );
      expect(
        () => Prescription.fromJson(PrescriptionType.loadReps, const {
          'schema_v': 1,
          'sets': 3,
          'reps_min': 8,
          'reps_max': 10,
          'unit': 'lbs',
        }),
        throwsFormatException,
      );
      expect(
        () => Prescription.fromJson(PrescriptionType.loadReps, const {
          'schema_v': 1,
          'sets': 3.5,
          'reps_min': 8,
          'reps_max': 10,
        }),
        throwsFormatException,
      );
      expect(
        () => Prescription.fromJson(PrescriptionType.timeInterval, const {
          'schema_v': 1,
          'rounds': 10,
          'work_sec': 40,
          'rest_sec': 20,
          'target_calories': '10',
        }),
        throwsFormatException,
      );
      expect(
        () => Prescription.fromJson(PrescriptionType.timeInterval, const {
          'schema_v': 1,
          'rounds': 10,
          'work_sec': 40,
          'rest_sec': 20,
          'target_cals': 10,
        }),
        throwsFormatException,
      );
      expect(
        () => Prescription.fromJson(PrescriptionType.pct1rm, const {
          'schema_v': 1,
          'sets': 4,
          'reps_min': 8,
          'reps_max': 5,
          'pct_1rm': 0.8,
        }),
        throwsFormatException,
      );
    });

    test('round-trips all 5 MetricResult types and rejects invalid inputs', () {
      const results = <MetricResult>[
        StrengthSetResult(reps: 5, load: 225, unit: WeightUnit.lb, rpe: 8.5),
        ConditioningRoundResult(
          elapsedSeconds: 42,
          repsCompleted: 18,
          calories: 15,
          avgWatts: 280,
        ),
        DistanceSplitResult(distanceMeters: 500, elapsedSeconds: 105.4),
        SkillDrillResult(attempts: 3, qualityRating: 5, peakVelocityMs: 8.7),
        MobilityHoldResult(
          holdSeconds: 60,
          completedBothSides: true,
          discomfortFlag: true,
        ),
      ];

      for (final res in results) {
        final encoded = res.toJson();
        final decoded = MetricResult.fromJson(res.resultType, encoded);
        expect(decoded.resultType, res.resultType);
        expect(decoded.toJson(), equals(encoded));
      }

      expect(
        () => MetricResult.fromJson('unknown', const {'schema_v': 1}),
        throwsFormatException,
      );
      expect(
        () => MetricResult.fromJson('strength_set', const {'schema_v': 99}),
        throwsFormatException,
      );
      expect(
        () => MetricResult.fromJson('strength_set', const {
          'schema_v': 1,
          'reps': 5,
          'load': 100,
          'unit': 'LB',
        }),
        throwsFormatException,
      );
      expect(
        () => MetricResult.fromJson('skill_drill', const {
          'schema_v': 1,
          'attempts': 3,
          'quality_rating': 6,
        }),
        throwsFormatException,
      );
    });

    test(
      'round-trips all 5 BlockTimerConfig modes and rejects invalid modes',
      () {
        const timers = <BlockTimerConfig>[
          RestCountdownTimer(restSeconds: 150),
          EmomTimer(intervalSeconds: 60, rounds: 12),
          AmrapTimer(durationSeconds: 720),
          ForTimeTimer(timeCapSeconds: 900),
          IntervalTimer(workSeconds: 40, restSeconds: 20, rounds: 8),
        ];

        for (final t in timers) {
          final encoded = t.toJson();
          final decoded = BlockTimerConfig.fromJson(encoded);
          expect(decoded.mode, t.mode);
          expect(decoded.toJson(), equals(encoded));
        }

        expect(
          () =>
              BlockTimerConfig.fromJson(const {'schema_v': 2, 'mode': 'emom'}),
          throwsFormatException,
        );
        expect(
          () => BlockTimerConfig.fromJson(const {'schema_v': 1, 'mode': 'bad'}),
          throwsFormatException,
        );
        expect(
          () => BlockTimerConfig.fromJson(const {
            'schema_v': 1,
            'mode': 'emom',
            'interval_sec': 0,
            'rounds': 5,
          }),
          throwsFormatException,
        );
      },
    );
  });

  group('LoadCalculator & Sync primitives', () {
    test('computes %1RM loads, enforces positive rounding floor & bounds', () {
      expect(
        LoadCalculator.targetLoadFromPct1Rm(
          oneRepMax: 140,
          pct1rm: 0.80,
          unit: WeightUnit.kg,
        ),
        112.5,
      );
      expect(
        LoadCalculator.targetLoadFromPct1Rm(
          oneRepMax: 315,
          pct1rm: 0.80,
          unit: WeightUnit.lb,
        ),
        250.0,
      );
      expect(
        LoadCalculator.targetLoadFromPct1Rm(
          oneRepMax: 140,
          pct1rm: 0.80,
          unit: WeightUnit.kg,
          deloadFactor: 0.85,
        ),
        95.0,
      );
      // Light deloaded lift must clamp to minimum one increment rather than 0.0
      expect(
        LoadCalculator.targetLoadFromPct1Rm(
          oneRepMax: 10,
          pct1rm: 0.30,
          unit: WeightUnit.lb,
          deloadFactor: 0.70,
        ),
        5.0,
      );

      // Invalid bounds, NaN, Infinity, zero increment, deload > 1.50
      expect(
        () => LoadCalculator.targetLoadFromPct1Rm(
          oneRepMax: double.nan,
          pct1rm: 0.8,
          unit: WeightUnit.kg,
        ),
        throwsArgumentError,
      );
      expect(
        () => LoadCalculator.targetLoadFromPct1Rm(
          oneRepMax: double.infinity,
          pct1rm: 0.8,
          unit: WeightUnit.kg,
        ),
        throwsArgumentError,
      );
      expect(
        () => LoadCalculator.targetLoadFromPct1Rm(
          oneRepMax: 100,
          pct1rm: 0.8,
          unit: WeightUnit.kg,
          roundingIncrement: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => LoadCalculator.targetLoadFromPct1Rm(
          oneRepMax: 100,
          pct1rm: 0.8,
          unit: WeightUnit.kg,
          deloadFactor: 1.51,
        ),
        throwsArgumentError,
      );
      expect(
        () => LoadCalculator.targetLoadFromPct1Rm(
          oneRepMax: 100,
          pct1rm: 1.5,
          unit: WeightUnit.kg,
        ),
        throwsArgumentError,
      );
      expect(
        () => LoadCalculator.roundToIncrement(rawLoad: -5, increment: 2.5),
        throwsArgumentError,
      );

      expect(LoadCalculator.estimateOneRepMax(load: 120, reps: 1), 120);
      expect(
        LoadCalculator.estimateOneRepMax(load: 100, reps: 6),
        closeTo(120.0, 0.001),
      );
      expect(
        () => LoadCalculator.estimateOneRepMax(load: 100, reps: 0),
        throwsArgumentError,
      );
      expect(
        () => LoadCalculator.estimateOneRepMax(load: 100, reps: 13),
        throwsArgumentError,
      );
      expect(
        () => LoadCalculator.estimateOneRepMax(load: double.nan, reps: 5),
        throwsArgumentError,
      );
    });

    test(
      'UUIDv7 ordering, OutboxOperation retry increment & capped backoff',
      () {
        final t1 = DateTime.utc(2026, 12, 26, 10, 0, 0);
        final t2 = DateTime.utc(2026, 12, 26, 10, 0, 1);
        final id1 = UuidV7.generate(now: t1);
        final id2 = UuidV7.generate(now: t2);

        expect(id1.length, 36);
        expect(id1[14], '7');
        expect(id2.compareTo(id1), greaterThan(0));

        final op = OutboxOperation(
          id: id1,
          clubId: 'c1',
          entityType: OutboxEntityType.setLog,
          entityId: id2,
          idempotencyKey: 'k1',
          payload: const {'schema_v': 1},
          clientUpdatedAt: t1,
        );
        expect(op.incrementAttempts().attempts, 1);

        expect(
          SyncConflictResolver.resolveSessionStatus(
            current: SessionStatus.completed,
            incoming: SessionStatus.inProgress,
          ),
          SessionStatus.completed,
        );
        expect(
          SyncConflictResolver.resolveSessionStatus(
            current: SessionStatus.inProgress,
            incoming: SessionStatus.completed,
          ),
          SessionStatus.completed,
        );
        expect(
          SyncConflictResolver.nextRetryDelay(1),
          const Duration(seconds: 2),
        );
        expect(
          SyncConflictResolver.nextRetryDelay(10),
          const Duration(seconds: 60),
        );
      },
    );
  });

  group('Canonical Entities, Postgres Parity & ScalingResolver', () {
    // Matches exact Postgres `workout_templates` + PostgREST relational `workout_blocks` / `block_items`
    // and exact `supabase/seed.sql` JSON payloads (with schema_v: 1 and no `category` column on row).
    final seedPostgrestRowJson = <String, Object?>{
      'id': '01940000-0000-7000-8000-000000002201',
      'club_id': '01940000-0000-7000-8000-000000000001',
      'program_week_id': '01940000-0000-7000-8000-000000002101',
      'day_of_week': 1,
      'title': 'Lower Strength + 12-Min Row EMOM',
      'estimated_minutes': 55,
      'coach_brief': 'Hit crisp bar speed before pacing the EMOM.',
      'version': 1,
      'workout_blocks': [
        {
          'id': '01940000-0000-7000-8000-000000002302',
          'club_id': '01940000-0000-7000-8000-000000000001',
          'workout_template_id': '01940000-0000-7000-8000-000000002201',
          'position': 1,
          'block_type': 'emom',
          'title': 'B. Aerobic Power EMOM 12',
          'timer_config': {
            'schema_v': 1,
            'mode': 'emom',
            'interval_sec': 60,
            'rounds': 12,
          },
          'scaling_overrides': {
            'foundations': {
              'schema_v': 1,
              'timer_config': {
                'schema_v': 1,
                'mode': 'emom',
                'interval_sec': 60,
                'rounds': 10,
              },
              'notes': 'Focus on rhythmic nasal breathing between pulls.',
            },
          },
          'notes': 'Hold sustainable 80% output.',
          'block_items': [
            {
              'id': '01940000-0000-7000-8000-000000002402',
              'club_id': '01940000-0000-7000-8000-000000000001',
              'workout_block_id': '01940000-0000-7000-8000-000000002302',
              'exercise_id': 'ex-row',
              'position': 0,
              'prescription_type': 'time_interval',
              'prescription': {
                'schema_v': 1,
                'rounds': 12,
                'work_sec': 45,
                'rest_sec': 15,
                'target_calories': 15,
              },
              'scaling_variants': {
                'foundations': {
                  'schema_v': 1,
                  'rounds': 10,
                  'work_sec': 40,
                  'rest_sec': 20,
                  'target_calories': 10,
                },
              },
              'rest_seconds': 15,
            },
          ],
        },
        {
          'id': '01940000-0000-7000-8000-000000002301',
          'club_id': '01940000-0000-7000-8000-000000000001',
          'workout_template_id': '01940000-0000-7000-8000-000000002201',
          'position': 0,
          'block_type': 'straight_sets',
          'title': 'A. Primary Lower Strength',
          'timer_config': {
            'schema_v': 1,
            'mode': 'rest_countdown',
            'rest_sec': 150,
          },
          'block_items': [
            {
              'id': '01940000-0000-7000-8000-000000002401',
              'club_id': '01940000-0000-7000-8000-000000000001',
              'workout_block_id': '01940000-0000-7000-8000-000000002301',
              'exercise_id': 'ex-back-squat',
              'position': 0,
              'prescription_type': 'pct_1rm',
              'prescription': {
                'schema_v': 1,
                'sets': 4,
                'reps_min': 5,
                'reps_max': 5,
                'pct_1rm': 0.80,
                'target_rpe': 8.0,
              },
              'scaling_variants': {
                'foundations': {
                  'schema_v': 1,
                  'prescription_type': 'rpe_rir',
                  'exercise_id': 'ex-goblet-squat',
                  'rest_seconds': 90,
                  'tempo': '3110',
                  'sets': 3,
                  'reps_min': 8,
                  'reps_max': 8,
                  'target_rpe': 7.0,
                },
              },
              'rest_seconds': 150,
              'tempo': '31X0',
            },
          ],
        },
        {
          'id': '01940000-0000-7000-8000-000000002303',
          'club_id': '01940000-0000-7000-8000-000000000001',
          'workout_template_id': '01940000-0000-7000-8000-000000002201',
          'position': 2,
          'block_type': 'mobility_flow',
          'title': 'C. Hip & T-Spine Down-Regulation',
          'block_items': [
            {
              'id': '01940000-0000-7000-8000-000000002403',
              'club_id': '01940000-0000-7000-8000-000000000001',
              'workout_block_id': '01940000-0000-7000-8000-000000002303',
              'exercise_id': 'ex-9090',
              'position': 0,
              'prescription_type': 'hold_breath',
              'prescription': {
                'schema_v': 1,
                'sets': 2,
                'hold_sec': 60,
                'unilateral': true,
                'breath_cadence': '4-2-6',
              },
              'rest_seconds': 0,
            },
          ],
        },
      ],
    };

    test(
      'parses raw PostgREST row without category and exposes clean toRowJson()',
      () {
        final template = WorkoutTemplate.fromJson(seedPostgrestRowJson);
        expect(template.category, isNull);
        expect(template.blocks.map((b) => b.position), [0, 1, 2]);
        expect(template.requiresNonMedicalBoundary, isTrue);

        final rowJson = template.toRowJson();
        expect(rowJson.containsKey('category'), isFalse);
        expect(rowJson.containsKey('blocks'), isFalse);

        final blockRowJson = template.blocks.first.toRowJson();
        expect(blockRowJson.containsKey('items'), isFalse);

        final roundTripped = WorkoutTemplate.fromJson(template.toJson());
        expect(roundTripped.blocks.length, 3);
      },
    );

    test(
      'resolves Rx tier with explicit effectiveLoadUnit & missing benchmark',
      () {
        final template = WorkoutTemplate.fromJson(seedPostgrestRowJson);

        final withBenchmark = ScalingResolver.resolveTemplate(
          template: template,
          tier: ScalingTier.rx,
          unit: WeightUnit.kg,
          oneRepMaxByExerciseId: const {'ex-back-squat': 140.0},
        );
        expect(withBenchmark.requiresNonMedicalBoundary, isTrue);
        final squat = withBenchmark.blocks[0].items.first;
        expect(squat.wasScaled, isFalse);
        expect(squat.computedTargetLoad, 112.5);
        expect(squat.effectiveLoadUnit, WeightUnit.kg);
        expect(squat.requiresBenchmarkForAutoLoad, isFalse);

        final withoutBenchmark = ScalingResolver.resolveTemplate(
          template: template,
          tier: ScalingTier.rx,
          unit: WeightUnit.kg,
        );
        expect(
          withoutBenchmark.blocks[0].items.first.computedTargetLoad,
          isNull,
        );
        expect(
          withoutBenchmark.blocks[0].items.first.effectiveLoadUnit,
          isNull,
        );
        expect(
          withoutBenchmark.blocks[0].items.first.requiresBenchmarkForAutoLoad,
          isTrue,
        );

        // Corrupt negative/NaN benchmark throws instead of silently masquerading as missing
        expect(
          () => ScalingResolver.resolveTemplate(
            template: template,
            tier: ScalingTier.rx,
            unit: WeightUnit.kg,
            oneRepMaxByExerciseId: const {'ex-back-squat': -100.0},
          ),
          throwsArgumentError,
        );
      },
    );

    test(
      'resolves Foundations cross-type override, movement swap & block patch',
      () {
        final template = WorkoutTemplate.fromJson(seedPostgrestRowJson);
        final foundations = ScalingResolver.resolveTemplate(
          template: template,
          tier: ScalingTier.foundations,
          unit: WeightUnit.kg,
        );

        final squat = foundations.blocks[0].items.first;
        expect(squat.wasScaled, isTrue);
        expect(squat.effectiveExerciseId, 'ex-goblet-squat');
        expect(squat.effectiveRestSeconds, 90);
        expect(squat.effectiveTempo, '3110');
        expect(squat.effectivePrescription, isA<RpeRirPrescription>());
        expect(squat.requiresBenchmarkForAutoLoad, isFalse);

        final emomBlock = foundations.blocks[1];
        expect((emomBlock.effectiveTimerConfig! as EmomTimer).rounds, 10);
        expect(emomBlock.effectiveNotes, contains('nasal breathing'));
        final emomRx =
            emomBlock.items.first.effectivePrescription
                as TimeIntervalPrescription;
        expect(emomRx.rounds, 10);
        expect(emomRx.targetCalories, 10);
      },
    );

    test(
      'preserves LoadRepsPrescription unit & validates empty template bounds',
      () {
        // Club unit kg, but prescription explicitly specified in lb (must NOT apply kg step or hide unit)
        const lbItem = BlockItem(
          id: 'i1',
          clubId: 'c1',
          workoutBlockId: 'b1',
          exerciseId: 'ex-bench',
          position: 0,
          prescription: LoadRepsPrescription(
            sets: 4,
            repsMin: 6,
            repsMax: 6,
            targetLoad: 185,
            unit: WeightUnit.lb,
          ),
        );
        final resolved = ScalingResolver.resolveItem(
          item: lbItem,
          tier: ScalingTier.performance,
          unit: WeightUnit.kg,
          roundingIncrement: 2.5,
          deloadFactor: 0.85,
        );
        expect(resolved.effectiveLoadUnit, WeightUnit.lb);
        expect(
          resolved.computedTargetLoad,
          155.0,
        ); // 185 * 0.85 = 157.25 -> nearest 5 lb = 155

        // Empty template still enforces deloadFactor and roundingIncrement bounds
        const emptyTemplate = WorkoutTemplate(
          id: 't1',
          clubId: 'c1',
          programWeekId: 'w1',
          dayOfWeek: 2,
          title: 'Pure Strength',
          category: ProgramCategory.strengthHypertrophy,
        );
        expect(emptyTemplate.requiresNonMedicalBoundary, isFalse);
        expect(
          () => ScalingResolver.resolveTemplate(
            template: emptyTemplate,
            tier: ScalingTier.rx,
            unit: WeightUnit.kg,
            deloadFactor: -1.0,
          ),
          throwsArgumentError,
        );
        expect(
          () => ScalingResolver.resolveTemplate(
            template: emptyTemplate,
            tier: ScalingTier.rx,
            unit: WeightUnit.kg,
            roundingIncrement: 0,
          ),
          throwsArgumentError,
        );
      },
    );

    test(
      'propagates non-medical boundary for mobility_recovery & resolved hold_breath',
      () {
        const recoveryOnly = WorkoutTemplate(
          id: 't-rec',
          clubId: 'c1',
          programWeekId: 'w1',
          dayOfWeek: 7,
          title: 'Sunday Mobility',
          category: ProgramCategory.mobilityRecovery,
        );
        expect(recoveryOnly.requiresNonMedicalBoundary, isTrue);

        // Non-mobility block whose Foundations scaling switches to hold_breath
        const scaledToHold = WorkoutTemplate(
          id: 't-str',
          clubId: 'c1',
          programWeekId: 'w1',
          dayOfWeek: 3,
          title: 'Strength Block',
          category: ProgramCategory.strengthHypertrophy,
          blocks: [
            WorkoutBlock(
              id: 'b1',
              clubId: 'c1',
              workoutTemplateId: 't-str',
              position: 0,
              blockType: BlockType.straightSets,
              title: 'A. Primary',
              items: [
                BlockItem(
                  id: 'i1',
                  clubId: 'c1',
                  workoutBlockId: 'b1',
                  exerciseId: 'ex1',
                  position: 0,
                  prescription: RpeRirPrescription(
                    sets: 3,
                    repsMin: 8,
                    repsMax: 8,
                    targetRpe: 7.5,
                  ),
                  scalingVariants: {
                    ScalingTier.foundations: TierScalingOverride(
                      prescriptionType: PrescriptionType.holdBreath,
                      prescriptionPatch: {
                        'sets': 2,
                        'hold_sec': 45,
                        'unilateral': true,
                      },
                    ),
                  },
                ),
              ],
            ),
          ],
        );
        expect(scaledToHold.requiresNonMedicalBoundary, isTrue);

        final rxResolved = ScalingResolver.resolveTemplate(
          template: scaledToHold,
          tier: ScalingTier.rx,
          unit: WeightUnit.kg,
        );
        // Template-level non-medical boundary propagates conservatively whenever
        // any scaling variant switches to hold_breath (matching publish RPC guard).
        expect(rxResolved.requiresNonMedicalBoundary, isTrue);

        final foundationsResolved = ScalingResolver.resolveTemplate(
          template: scaledToHold,
          tier: ScalingTier.foundations,
          unit: WeightUnit.kg,
        );
        expect(foundationsResolved.requiresNonMedicalBoundary, isTrue);
      },
    );

    test(
      'round-trips AthleteBenchmark (including numeric string), Session & SetLog',
      () {
        final now = DateTime.utc(2026, 12, 26, 14, 0);

        final fromNumericString = AthleteBenchmark.fromJson({
          'id': 'bm-1',
          'club_id': 'c1',
          'athlete_id': 'u1',
          'exercise_id': 'ex-back-squat',
          'metric_key': '1rm',
          'value': '142.500',
          'unit': 'kg',
          'measured_at': now.toIso8601String(),
          'source_session_id': 's1',
        });
        expect(fromNumericString.value, 142.5);
        expect(
          AthleteBenchmark.fromJson(fromNumericString.toJson()).toJson(),
          equals(fromNumericString.toJson()),
        );

        final session = WorkoutSession(
          id: UuidV7.generate(now: now),
          clubId: 'c1',
          groupId: 'g1',
          athleteId: 'u1',
          workoutTemplateId: 't1',
          scheduledFor: '2026-12-26',
          selectedTier: ScalingTier.rx,
          startedAt: now,
          completedAt: now.add(const Duration(minutes: 50)),
          status: SessionStatus.completed,
          readinessScore: 4,
          sorenessScore: 2,
          sessionRpe: 8,
          athleteNotes: 'Strong bar speed',
          clientUpdatedAt: now.add(const Duration(minutes: 50)),
        );
        expect(
          WorkoutSession.fromJson(session.toJson()).toJson(),
          equals(session.toJson()),
        );

        final setLog = SetLog(
          id: UuidV7.generate(now: now),
          clubId: 'c1',
          workoutSessionId: session.id,
          workoutBlockId: 'b1',
          blockItemId: 'i1',
          exerciseId: 'ex-back-squat',
          setIndex: 1,
          result: const StrengthSetResult(reps: 5, load: 112.5, rpe: 8.0),
          isPr: true,
          idempotencyKey: '${session.id}:i1:1',
          completedAt: now,
          clientUpdatedAt: now,
        );
        expect(
          SetLog.fromJson(setLog.toJson()).toJson(),
          equals(setLog.toJson()),
        );
      },
    );

    test(
      'eagerly rejects invalid scaling_variants, typos, and malformed rows with FormatException',
      () {
        // Missing schema_v inside scaling_variants
        expect(
          () => BlockItem.fromJson(const {
            'id': 'i1',
            'club_id': 'c1',
            'workout_block_id': 'b1',
            'exercise_id': 'e1',
            'position': 0,
            'prescription_type': 'time_interval',
            'prescription': {
              'schema_v': 1,
              'rounds': 12,
              'work_sec': 45,
              'rest_sec': 15,
            },
            'scaling_variants': {
              'foundations': {'rounds': 10},
            },
          }),
          throwsFormatException,
        );

        // Typo key inside scaling_variants rejected eagerly at parse time
        expect(
          () => BlockItem.fromJson(const {
            'id': 'i1',
            'club_id': 'c1',
            'workout_block_id': 'b1',
            'exercise_id': 'e1',
            'position': 0,
            'prescription_type': 'time_interval',
            'prescription': {
              'schema_v': 1,
              'rounds': 12,
              'work_sec': 45,
              'rest_sec': 15,
            },
            'scaling_variants': {
              'foundations': {'schema_v': 1, 'target_cals': 10},
            },
          }),
          throwsFormatException,
        );

        // Empty exercise_id or negative rest_seconds in scaling_variants rejected
        expect(
          () => TierScalingOverride.fromJson(const {
            'schema_v': 1,
            'exercise_id': '',
          }),
          throwsFormatException,
        );
        expect(
          () => TierScalingOverride.fromJson(const {
            'schema_v': 1,
            'rest_seconds': -10,
          }),
          throwsFormatException,
        );
        expect(
          () => const TierScalingOverride(
            prescriptionPatch: {'exercise_id': 'sneaky'},
          ).toJson(),
          throwsFormatException,
        );

        // Malformed blocks/items list throws FormatException (NOT TypeError)
        expect(
          () => WorkoutTemplate.fromJson(const {
            'id': 't1',
            'club_id': 'c1',
            'program_week_id': 'w1',
            'day_of_week': 1,
            'title': 'Bad',
            'blocks': 'not-a-list',
          }),
          throwsFormatException,
        );
        expect(
          () => WorkoutBlock.fromJson(const {
            'id': 'b1',
            'club_id': 'c1',
            'workout_template_id': 't1',
            'position': 0,
            'block_type': 'emom',
            'title': 'Bad',
            'items': {'not': 'list'},
          }),
          throwsFormatException,
        );

        // Missing AthleteBenchmark.value throws FormatException (NOT TypeError)
        expect(
          () => AthleteBenchmark.fromJson(const {
            'id': 'bm-1',
            'club_id': 'c1',
            'athlete_id': 'u1',
            'exercise_id': 'e1',
            'metric_key': '1rm',
            'unit': 'kg',
            'measured_at': '2026-12-26T00:00:00Z',
          }),
          throwsFormatException,
        );

        // Out-of-range WorkoutSession scores & invalid/impossible dates rejected cleanly
        expect(
          () => WorkoutSession.fromJson(const {
            'id': 's1',
            'club_id': 'c1',
            'group_id': 'g1',
            'athlete_id': 'u1',
            'scheduled_for': '12/26/2026',
            'started_at': '2026-12-26T10:00:00Z',
            'client_updated_at': '2026-12-26T10:00:00Z',
          }),
          throwsFormatException,
        );
        expect(
          () => WorkoutSession.fromJson(const {
            'id': 's1',
            'club_id': 'c1',
            'group_id': 'g1',
            'athlete_id': 'u1',
            'scheduled_for': '2026-02-31',
            'started_at': '2026-12-26T10:00:00Z',
            'client_updated_at': '2026-12-26T10:00:00Z',
          }),
          throwsFormatException,
        );
        expect(
          () => WorkoutSession.fromJson(const {
            'id': 's1',
            'club_id': 'c1',
            'group_id': 'g1',
            'athlete_id': 'u1',
            'scheduled_for': '2026-12-26',
            'started_at': '2026-12-26T10:00:00Z',
            'client_updated_at': '2026-12-26T10:00:00Z',
            'readiness_score': 6,
          }),
          throwsFormatException,
        );
        expect(
          () => WorkoutSession.fromJson(const {
            'id': 's1',
            'club_id': 'c1',
            'group_id': 'g1',
            'athlete_id': 'u1',
            'scheduled_for': '2026-12-26',
            'started_at': '2026-12-26T10:00:00Z',
            'client_updated_at': '2026-12-26T10:00:00Z',
            'session_rpe': 11,
          }),
          throwsFormatException,
        );
      },
    );
  });
}
