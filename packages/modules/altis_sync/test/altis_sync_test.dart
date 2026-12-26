import 'package:altis_core/altis_core.dart';
import 'package:altis_sync/altis_sync.dart';
import 'package:test/test.dart';

final class _FlakyTransport implements SyncTransport {
  int calls = 0;
  final Set<String> acceptedKeys = <String>{};

  @override
  Future<Result<Set<String>>> pushBatch(List<OutboxOperation> batch) async {
    calls += 1;
    if (calls <= 2) {
      return const Err<Set<String>>(SyncFailure('Offline timeout'));
    }
    for (final op in batch) {
      acceptedKeys.add(op.idempotencyKey);
    }
    return Ok<Set<String>>(batch.map((e) => e.idempotencyKey).toSet());
  }
}

void main() {
  test(
    'OutboxSyncWorker survives retry storms with zero duplicate commits',
    () async {
      final store = InMemoryOutboxStore();
      final transport = _FlakyTransport();
      final worker = OutboxSyncWorker(store: store, transport: transport);

      final op = OutboxOperation(
        id: UuidV7.generate(),
        clubId: UuidV7.generate(),
        entityType: OutboxEntityType.setLog,
        entityId: UuidV7.generate(),
        idempotencyKey: 'session-1:item-1:set-1',
        payload: const StrengthSetResult(
          reps: 5,
          load: 112.5,
          rpe: 8.0,
        ).toJson(),
        clientUpdatedAt: DateTime.utc(2026, 12, 26, 12, 0),
      );

      // Enqueue twice with identical idempotency key to simulate duplicate local tap/replay
      await store.enqueue(op);
      await store.enqueue(op);
      expect(store.length, 1);

      // First two flushes fail offline
      expect(await worker.flushOnce(), isA<Err<int>>());
      expect(await worker.flushOnce(), isA<Err<int>>());
      expect((await store.pendingBatch()).first.attempts, 2);

      // Third flush succeeds and drains queue cleanly
      final res = await worker.flushOnce();
      expect(res, isA<Ok<int>>());
      expect(store.length, 0);
      expect(transport.acceptedKeys, {'session-1:item-1:set-1'});
    },
  );
}
