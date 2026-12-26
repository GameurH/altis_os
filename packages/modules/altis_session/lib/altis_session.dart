library altis_session;

import 'package:altis_core/altis_core.dart';
import 'package:altis_sync/altis_sync.dart';

/// Offline-first set logger that writes atomically to the local OutboxStore without awaiting network I/O.
final class GymFloorSetLogger {
  const GymFloorSetLogger(this._outbox);

  final OutboxStore _outbox;

  Future<String> logSet({
    required String clubId,
    required String sessionId,
    required String blockItemId,
    required int setIndex,
    required MetricResult result,
  }) async {
    final id = UuidV7.generate();
    final idempotencyKey = '$sessionId:$blockItemId:$setIndex';
    final now = DateTime.now().toUtc();
    await _outbox.enqueue(
      OutboxOperation(
        id: id,
        clubId: clubId,
        entityType: OutboxEntityType.setLog,
        entityId: id,
        idempotencyKey: idempotencyKey,
        payload: {
          'workout_session_id': sessionId,
          'block_item_id': blockItemId,
          'set_index': setIndex,
          'result_type': result.resultType,
          'metrics': result.toJson(),
        },
        clientUpdatedAt: now,
      ),
    );
    return id;
  }
}
