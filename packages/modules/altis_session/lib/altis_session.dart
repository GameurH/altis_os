library altis_session;

import 'package:altis_core/altis_core.dart';
import 'package:altis_sync/altis_sync.dart';

/// Offline-first set logger that writes atomically to Drift/SQLite + `sync_outbox`
/// without awaiting network I/O on the gym-floor UI critical path.
final class GymFloorSetLogger {
  const GymFloorSetLogger(this._outbox);

  final OutboxStore _outbox;

  Future<String> logSet({
    required String clubId,
    required String sessionId,
    required String exerciseId,
    required int setIndex,
    required MetricResult result,
    String? workoutBlockId,
    String? blockItemId,
    bool isPr = false,
    DateTime? now,
  }) async {
    final timestamp = (now ?? DateTime.now().toUtc()).toUtc();
    final id = UuidV7.generate(now: timestamp);
    final idempotencyKey = '$sessionId:${blockItemId ?? exerciseId}:$setIndex';
    final setLog = SetLog(
      id: id,
      clubId: clubId,
      workoutSessionId: sessionId,
      workoutBlockId: workoutBlockId,
      blockItemId: blockItemId,
      exerciseId: exerciseId,
      setIndex: setIndex,
      result: result,
      isPr: isPr,
      idempotencyKey: idempotencyKey,
      completedAt: timestamp,
      clientUpdatedAt: timestamp,
    );

    if (_outbox case final LocalExecutionStore localStore) {
      await localStore.saveSetLogAtomic(setLog);
    } else {
      await _outbox.enqueue(
        OutboxOperation(
          id: id,
          clubId: clubId,
          entityType: OutboxEntityType.setLog,
          entityId: id,
          idempotencyKey: idempotencyKey,
          payload: setLog.toJson(),
          clientUpdatedAt: timestamp,
        ),
      );
    }
    return id;
  }
}
