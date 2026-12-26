library altis_sync;

import 'package:altis_core/altis_core.dart';

/// Transport abstraction implemented by the Supabase PostgREST/RPC adapter (`sync_push_batch`).
abstract interface class SyncTransport {
  Future<Result<Set<String>>> pushBatch(List<OutboxOperation> batch);
}

/// Local transactional outbox contract implemented by Drift/SQLite on device.
abstract interface class OutboxStore {
  Future<void> enqueue(OutboxOperation operation);
  Future<List<OutboxOperation>> pendingBatch({int limit = 50});
  Future<void> acknowledge(Set<String> idempotencyKeys);
  Future<void> recordFailure(String idempotencyKey);
}

/// Offline-first outbox flusher enforcing batch bounds, idempotency deduplication, and retries.
final class OutboxSyncWorker {
  OutboxSyncWorker({
    required this.store,
    required this.transport,
    this.maxBatchSize = 50,
  });

  final OutboxStore store;
  final SyncTransport transport;
  final int maxBatchSize;

  Future<Result<int>> flushOnce() async {
    final batch = await store.pendingBatch(limit: maxBatchSize);
    if (batch.isEmpty) return const Ok<int>(0);

    final pushResult = await transport.pushBatch(batch);
    return pushResult.fold(
      onOk: (ackedKeys) async {
        await store.acknowledge(ackedKeys);
        return Ok<int>(ackedKeys.length);
      },
      onErr: (failure) async {
        for (final op in batch) {
          await store.recordFailure(op.idempotencyKey);
        }
        return Err<int>(failure);
      },
    );
  }
}

/// Deterministic in-memory OutboxStore for unit and fault-injection testing.
final class InMemoryOutboxStore implements OutboxStore {
  final Map<String, OutboxOperation> _entries = <String, OutboxOperation>{};

  int get length => _entries.length;

  @override
  Future<void> enqueue(OutboxOperation operation) async {
    final existing = _entries[operation.idempotencyKey];
    if (existing == null ||
        !operation.clientUpdatedAt.isBefore(existing.clientUpdatedAt)) {
      _entries[operation.idempotencyKey] = operation;
    }
  }

  @override
  Future<List<OutboxOperation>> pendingBatch({int limit = 50}) async {
    final ordered = _entries.values.toList()
      ..sort((a, b) => a.clientUpdatedAt.compareTo(b.clientUpdatedAt));
    return ordered.take(limit).toList(growable: false);
  }

  @override
  Future<void> acknowledge(Set<String> idempotencyKeys) async {
    for (final key in idempotencyKeys) {
      _entries.remove(key);
    }
  }

  @override
  Future<void> recordFailure(String idempotencyKey) async {
    final current = _entries[idempotencyKey];
    if (current != null) {
      _entries[idempotencyKey] = current.incrementAttempts();
    }
  }
}
