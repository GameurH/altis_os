import 'package:altis_core/altis_core.dart';
import 'package:test/test.dart';

void main() {
  group('Polymorphic Prescription codecs (all 5 categories)', () {
    test('round-trips Strength %1RM prescription', () {
      const original = Pct1RmPrescription(
        sets: 4,
        repsMin: 5,
        repsMax: 5,
        pct1rm: 0.80,
        targetRpe: 8.0,
      );
      final decoded =
          Prescription.fromJson(PrescriptionType.pct1rm, original.toJson())
              as Pct1RmPrescription;

      expect(decoded.schemaVersion, 1);
      expect(decoded.sets, 4);
      expect(decoded.pct1rm, 0.80);
      expect(decoded.targetRpe, 8.0);
    });

    test('round-trips Conditioning interval prescription & EMOM timer', () {
      const rx = TimeIntervalPrescription(
        rounds: 12,
        workSeconds: 45,
        restSeconds: 15,
        targetCalories: 15,
      );
      final decodedRx =
          Prescription.fromJson(PrescriptionType.timeInterval, rx.toJson())
              as TimeIntervalPrescription;
      expect(decodedRx.rounds, 12);
      expect(decodedRx.targetCalories, 15);

      const timer = EmomTimer(intervalSeconds: 60, rounds: 12);
      final decodedTimer =
          BlockTimerConfig.fromJson(timer.toJson()) as EmomTimer;
      expect(decodedTimer.intervalSeconds, 60);
      expect(decodedTimer.rounds, 12);
    });

    test('round-trips Sport-Specific drill quality prescription & result', () {
      const rx = DrillQualityPrescription(
        sets: 5,
        attemptsPerSet: 3,
        focusCue: 'Aggressive shin angle on first 3 steps',
      );
      final decoded =
          Prescription.fromJson(PrescriptionType.drillQuality, rx.toJson())
              as DrillQualityPrescription;
      expect(decoded.attemptsPerSet, 3);

      const res = SkillDrillResult(
        attempts: 3,
        qualityRating: 4,
        peakVelocityMs: 8.42,
      );
      final decodedRes =
          MetricResult.fromJson(res.resultType, res.toJson())
              as SkillDrillResult;
      expect(decodedRes.qualityRating, 4);
      expect(decodedRes.peakVelocityMs, closeTo(8.42, 0.001));
    });

    test(
      'marks Mobility/Recovery category as non-medical boundary required',
      () {
        expect(
          ProgramCategory.mobilityRecovery.requiresNonMedicalBoundary,
          isTrue,
        );
        expect(
          ProgramCategory.strengthHypertrophy.requiresNonMedicalBoundary,
          isFalse,
        );

        const hold = HoldBreathPrescription(
          sets: 2,
          holdSeconds: 60,
          unilateral: true,
          breathCadence: '4-2-6',
        );
        final decoded =
            Prescription.fromJson(PrescriptionType.holdBreath, hold.toJson())
                as HoldBreathPrescription;
        expect(decoded.unilateral, isTrue);
        expect(decoded.breathCadence, '4-2-6');
      },
    );

    test('rejects unsupported schema_v', () {
      expect(
        () => Prescription.fromJson(PrescriptionType.loadReps, const {
          'schema_v': 99,
          'sets': 3,
          'reps_min': 8,
          'reps_max': 10,
        }),
        throwsFormatException,
      );
    });
  });

  group('LoadCalculator & Sync primitives', () {
    test('rounds %1RM loads to club plate increments with deload factor', () {
      final kgTarget = LoadCalculator.targetLoadFromPct1Rm(
        oneRepMax: 140,
        pct1rm: 0.80,
        unit: WeightUnit.kg,
      );
      expect(kgTarget, 112.5);

      final deloadTarget = LoadCalculator.targetLoadFromPct1Rm(
        oneRepMax: 140,
        pct1rm: 0.80,
        unit: WeightUnit.kg,
        deloadFactor: 0.85,
      );
      expect(deloadTarget, 95.0);
    });

    test('UUIDv7 produces lexicographically time-ordered RFC 9562 IDs', () {
      final t1 = DateTime.utc(2026, 12, 26, 10, 0, 0);
      final t2 = DateTime.utc(2026, 12, 26, 10, 0, 1);
      final id1 = UuidV7.generate(now: t1);
      final id2 = UuidV7.generate(now: t2);

      expect(id1.length, 36);
      expect(id1[14], '7');
      expect(id2.compareTo(id1), greaterThan(0));
    });

    test('SyncConflictResolver prevents completed session regression', () {
      final resolved = SyncConflictResolver.resolveSessionStatus(
        current: SessionStatus.completed,
        incoming: SessionStatus.inProgress,
      );
      expect(resolved, SessionStatus.completed);
    });
  });
}
