import 'package:altis_core/altis_core.dart';

/// Quick-authoring polymorphic block & item presets covering all 10 [BlockType]s
/// and all 7 [PrescriptionType]s without per-category builders.
abstract final class ProgramBlockPreset {
  static WorkoutBlock strengthStraightSets({
    required String clubId,
    required String workoutTemplateId,
    required int position,
    required String exerciseId,
    String? blockId,
    String? itemId,
    String title = 'Primary Strength',
    int sets = 4,
    int repsMin = 5,
    int repsMax = 5,
    double pct1rm = 0.80,
    double? targetRpe = 8.0,
    double? fixedLoad,
    WeightUnit unit = WeightUnit.kg,
    int restSeconds = 150,
    String? tempo = '31X0',
    Map<ScalingTier, TierScalingOverride> scalingVariants =
        const <ScalingTier, TierScalingOverride>{},
  }) {
    final id = blockId ?? UuidV7.generate();
    final prescription = fixedLoad == null
        ? Pct1RmPrescription(
            sets: sets,
            repsMin: repsMin,
            repsMax: repsMax,
            pct1rm: pct1rm,
            targetRpe: targetRpe,
          )
        : LoadRepsPrescription(
            sets: sets,
            repsMin: repsMin,
            repsMax: repsMax,
            targetLoad: fixedLoad,
            unit: unit,
          );
    return WorkoutBlock(
      id: id,
      clubId: clubId,
      workoutTemplateId: workoutTemplateId,
      position: position,
      blockType: BlockType.straightSets,
      title: title,
      timerConfig: RestCountdownTimer(restSeconds: restSeconds),
      items: <BlockItem>[
        BlockItem(
          id: itemId ?? UuidV7.generate(),
          clubId: clubId,
          workoutBlockId: id,
          exerciseId: exerciseId,
          position: 0,
          prescription: prescription,
          scalingVariants: scalingVariants,
          restSeconds: restSeconds,
          tempo: tempo,
        ),
      ],
    );
  }

  static WorkoutBlock superset({
    required String clubId,
    required String workoutTemplateId,
    required int position,
    required String primaryExerciseId,
    required String secondaryExerciseId,
    String? blockId,
    String title = 'Accessory Superset',
    int sets = 3,
    int repsMin = 8,
    int repsMax = 10,
    double targetRpe = 8.0,
    int restSeconds = 90,
  }) {
    final id = blockId ?? UuidV7.generate();
    final prescription = RpeRirPrescription(
      sets: sets,
      repsMin: repsMin,
      repsMax: repsMax,
      targetRpe: targetRpe,
      targetRir: 2,
    );
    return WorkoutBlock(
      id: id,
      clubId: clubId,
      workoutTemplateId: workoutTemplateId,
      position: position,
      blockType: BlockType.superset,
      title: title,
      timerConfig: RestCountdownTimer(restSeconds: restSeconds),
      items: <BlockItem>[
        BlockItem(
          id: UuidV7.generate(),
          clubId: clubId,
          workoutBlockId: id,
          exerciseId: primaryExerciseId,
          position: 0,
          prescription: prescription,
          restSeconds: 0,
        ),
        BlockItem(
          id: UuidV7.generate(),
          clubId: clubId,
          workoutBlockId: id,
          exerciseId: secondaryExerciseId,
          position: 1,
          prescription: prescription,
          restSeconds: restSeconds,
        ),
      ],
    );
  }

  static WorkoutBlock circuit({
    required String clubId,
    required String workoutTemplateId,
    required int position,
    required List<String> exerciseIds,
    String? blockId,
    String title = 'Mixed Circuit',
    int rounds = 4,
    int workSeconds = 40,
    int restSeconds = 20,
  }) {
    final id = blockId ?? UuidV7.generate();
    return WorkoutBlock(
      id: id,
      clubId: clubId,
      workoutTemplateId: workoutTemplateId,
      position: position,
      blockType: BlockType.circuit,
      title: title,
      timerConfig: IntervalTimer(
        workSeconds: workSeconds,
        restSeconds: restSeconds,
        rounds: rounds,
      ),
      items: <BlockItem>[
        for (var i = 0; i < exerciseIds.length; i++)
          BlockItem(
            id: UuidV7.generate(),
            clubId: clubId,
            workoutBlockId: id,
            exerciseId: exerciseIds[i],
            position: i,
            prescription: TimeIntervalPrescription(
              rounds: rounds,
              workSeconds: workSeconds,
              restSeconds: restSeconds,
            ),
            restSeconds: restSeconds,
          ),
      ],
    );
  }

  static WorkoutBlock conditioningEmom({
    required String clubId,
    required String workoutTemplateId,
    required int position,
    required String exerciseId,
    String? blockId,
    String? itemId,
    String title = 'Aerobic EMOM',
    int intervalSeconds = 60,
    int rounds = 12,
    int workSeconds = 45,
    int restSeconds = 15,
    int? targetCalories = 15,
    int? targetWatts,
    Map<ScalingTier, TierScalingOverride> scalingVariants =
        const <ScalingTier, TierScalingOverride>{},
  }) {
    final id = blockId ?? UuidV7.generate();
    return WorkoutBlock(
      id: id,
      clubId: clubId,
      workoutTemplateId: workoutTemplateId,
      position: position,
      blockType: BlockType.emom,
      title: title,
      timerConfig: EmomTimer(intervalSeconds: intervalSeconds, rounds: rounds),
      items: <BlockItem>[
        BlockItem(
          id: itemId ?? UuidV7.generate(),
          clubId: clubId,
          workoutBlockId: id,
          exerciseId: exerciseId,
          position: 0,
          prescription: TimeIntervalPrescription(
            rounds: rounds,
            workSeconds: workSeconds,
            restSeconds: restSeconds,
            targetCalories: targetCalories,
            targetWatts: targetWatts,
          ),
          scalingVariants: scalingVariants,
          restSeconds: restSeconds,
        ),
      ],
    );
  }

  static WorkoutBlock conditioningAmrap({
    required String clubId,
    required String workoutTemplateId,
    required int position,
    required String exerciseId,
    String? blockId,
    String title = 'AMRAP Conditioning',
    int durationSeconds = 720,
    int workSeconds = 60,
    int restSeconds = 0,
    int? targetCalories,
  }) {
    final id = blockId ?? UuidV7.generate();
    return WorkoutBlock(
      id: id,
      clubId: clubId,
      workoutTemplateId: workoutTemplateId,
      position: position,
      blockType: BlockType.amrap,
      title: title,
      timerConfig: AmrapTimer(durationSeconds: durationSeconds),
      items: <BlockItem>[
        BlockItem(
          id: UuidV7.generate(),
          clubId: clubId,
          workoutBlockId: id,
          exerciseId: exerciseId,
          position: 0,
          prescription: TimeIntervalPrescription(
            rounds: 1,
            workSeconds: workSeconds,
            restSeconds: restSeconds,
            targetCalories: targetCalories,
          ),
        ),
      ],
    );
  }

  static WorkoutBlock conditioningForTime({
    required String clubId,
    required String workoutTemplateId,
    required int position,
    required String exerciseId,
    String? blockId,
    String title = 'For Time Erg Piece',
    int timeCapSeconds = 900,
    int intervals = 4,
    double distanceMeters = 500,
    double? targetPaceSecPer500m,
  }) {
    final id = blockId ?? UuidV7.generate();
    return WorkoutBlock(
      id: id,
      clubId: clubId,
      workoutTemplateId: workoutTemplateId,
      position: position,
      blockType: BlockType.forTime,
      title: title,
      timerConfig: ForTimeTimer(timeCapSeconds: timeCapSeconds),
      items: <BlockItem>[
        BlockItem(
          id: UuidV7.generate(),
          clubId: clubId,
          workoutBlockId: id,
          exerciseId: exerciseId,
          position: 0,
          prescription: DistancePacePrescription(
            intervals: intervals,
            distanceMeters: distanceMeters,
            targetPaceSecPer500m: targetPaceSecPer500m,
          ),
        ),
      ],
    );
  }

  static WorkoutBlock conditioningInterval({
    required String clubId,
    required String workoutTemplateId,
    required int position,
    required String exerciseId,
    String? blockId,
    String title = 'Power Intervals',
    int rounds = 6,
    int workSeconds = 30,
    int restSeconds = 90,
    int? targetWatts,
  }) {
    final id = blockId ?? UuidV7.generate();
    return WorkoutBlock(
      id: id,
      clubId: clubId,
      workoutTemplateId: workoutTemplateId,
      position: position,
      blockType: BlockType.interval,
      title: title,
      timerConfig: IntervalTimer(
        workSeconds: workSeconds,
        restSeconds: restSeconds,
        rounds: rounds,
      ),
      items: <BlockItem>[
        BlockItem(
          id: UuidV7.generate(),
          clubId: clubId,
          workoutBlockId: id,
          exerciseId: exerciseId,
          position: 0,
          prescription: TimeIntervalPrescription(
            rounds: rounds,
            workSeconds: workSeconds,
            restSeconds: restSeconds,
            targetWatts: targetWatts,
          ),
          restSeconds: restSeconds,
        ),
      ],
    );
  }

  static WorkoutBlock sportSkillDrill({
    required String clubId,
    required String workoutTemplateId,
    required int position,
    required String exerciseId,
    String? blockId,
    String title = 'Technical Skill Drill',
    int sets = 4,
    int attemptsPerSet = 3,
    String focusCue = 'Aggressive first step and crisp posture',
    int restSeconds = 120,
  }) {
    final id = blockId ?? UuidV7.generate();
    return WorkoutBlock(
      id: id,
      clubId: clubId,
      workoutTemplateId: workoutTemplateId,
      position: position,
      blockType: BlockType.skillDrill,
      title: title,
      timerConfig: RestCountdownTimer(restSeconds: restSeconds),
      items: <BlockItem>[
        BlockItem(
          id: UuidV7.generate(),
          clubId: clubId,
          workoutBlockId: id,
          exerciseId: exerciseId,
          position: 0,
          prescription: DrillQualityPrescription(
            sets: sets,
            attemptsPerSet: attemptsPerSet,
            focusCue: focusCue,
          ),
          restSeconds: restSeconds,
        ),
      ],
    );
  }

  static WorkoutBlock mobilityFlow({
    required String clubId,
    required String workoutTemplateId,
    required int position,
    required String exerciseId,
    String? blockId,
    String title = 'Mobility & Down-Regulation',
    int sets = 2,
    int holdSeconds = 60,
    bool unilateral = true,
    String breathCadence = '4-2-6',
  }) {
    final id = blockId ?? UuidV7.generate();
    return WorkoutBlock(
      id: id,
      clubId: clubId,
      workoutTemplateId: workoutTemplateId,
      position: position,
      blockType: BlockType.mobilityFlow,
      title: title,
      items: <BlockItem>[
        BlockItem(
          id: UuidV7.generate(),
          clubId: clubId,
          workoutBlockId: id,
          exerciseId: exerciseId,
          position: 0,
          prescription: HoldBreathPrescription(
            sets: sets,
            holdSeconds: holdSeconds,
            unilateral: unilateral,
            breathCadence: breathCadence,
          ),
          restSeconds: 0,
        ),
      ],
    );
  }

  static WorkoutBlock benchmarkTest({
    required String clubId,
    required String workoutTemplateId,
    required int position,
    required String exerciseId,
    String? blockId,
    String title = 'Benchmark Assessment',
    int sets = 1,
    int repsMin = 1,
    int repsMax = 3,
    double targetRpe = 9.0,
    int restSeconds = 240,
  }) {
    final id = blockId ?? UuidV7.generate();
    return WorkoutBlock(
      id: id,
      clubId: clubId,
      workoutTemplateId: workoutTemplateId,
      position: position,
      blockType: BlockType.benchmarkTest,
      title: title,
      timerConfig: RestCountdownTimer(restSeconds: restSeconds),
      items: <BlockItem>[
        BlockItem(
          id: UuidV7.generate(),
          clubId: clubId,
          workoutBlockId: id,
          exerciseId: exerciseId,
          position: 0,
          prescription: RpeRirPrescription(
            sets: sets,
            repsMin: repsMin,
            repsMax: repsMax,
            targetRpe: targetRpe,
            targetRir: 1,
          ),
          restSeconds: restSeconds,
        ),
      ],
    );
  }
}
