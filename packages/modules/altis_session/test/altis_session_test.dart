import 'package:altis_core/altis_core.dart';
import 'package:altis_session/altis_session.dart';
import 'package:altis_sync/altis_sync.dart';
import 'package:test/test.dart';

void main() {
  test(
    'GymFloorSetLogger writes atomically to Drift local_set_logs + sync_outbox in <15ms',
    () async {
      final db = AltisLocalDatabase.inMemory();
      addTearDown(db.close);
      final store = DriftOutboxStore(db);
      final logger = GymFloorSetLogger(store);

      // Warm up schema creation before timing active gym-floor set write.
      await logger.logSet(
        clubId: 'club-1',
        sessionId: 'session-1',
        exerciseId: 'ex-squat',
        blockItemId: 'item-1',
        setIndex: 1,
        result: const StrengthSetResult(reps: 5, load: 100, rpe: 7.5),
        now: DateTime.utc(2026, 12, 26, 12, 0),
      );

      final sw = Stopwatch()..start();
      final id = await logger.logSet(
        clubId: 'club-1',
        sessionId: 'session-1',
        exerciseId: 'ex-squat',
        blockItemId: 'item-1',
        setIndex: 2,
        result: const StrengthSetResult(reps: 5, load: 105, rpe: 8.0),
        workoutBlockId: 'block-1',
        isPr: true,
        now: DateTime.utc(2026, 12, 26, 12, 2),
      );
      sw.stop();

      expect(sw.elapsedMilliseconds, lessThan(15));
      expect(id[14], '7'); // RFC 9562 UUIDv7

      final sets = await db.getSetLogsForSession('session-1');
      expect(sets.length, 2);
      expect(sets.last.isPr, isTrue);
      expect(sets.last.idempotencyKey, 'session-1:item-1:2');

      final pending = await store.pendingBatch();
      expect(pending.length, 2);
      expect(pending.last.entityType, OutboxEntityType.setLog);
      expect(pending.last.payload['workout_session_id'], 'session-1');
      expect(pending.last.payload['exercise_id'], 'ex-squat');
      expect(pending.last.payload['metrics'], isA<Map<String, Object?>>());
    },
  );
}
