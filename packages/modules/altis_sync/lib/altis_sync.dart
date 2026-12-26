library altis_sync;

import 'package:altis_core/altis_core.dart';

import 'src/altis_local_database.dart';

export 'src/altis_local_database.dart';
export 'src/drift_outbox_store.dart';
export 'src/supabase_sync_transport.dart';

/// Transport abstraction implemented by the Supabase PostgREST/RPC adapter (`sync_push_batch`).
abstract interface class SyncTransport {
  Future<Result<Set<String>>> pushBatch(List<OutboxOperation> batch);
}

/// Local transactional outbox contract implemented by Drift/SQLite on device.
abstract interface class OutboxStore {
  Future<void> enqueue(OutboxOperation operation);
  Future<List<OutboxOperation>> pendingBatch({int limit = 50, DateTime? now});
  Future<void> acknowledge(Set<String> idempotencyKeys);
  Future<void> recordFailure(
    String idempotencyKey, {
    DateTime? nextRetryAt,
    String? errorMessage,
  });
  Future<void> quarantine(
    OutboxOperation operation, {
    required String errorMessage,
    String? errorCode,
    DateTime? now,
  });
  Future<List<DeadLetterEntry>> deadLetters();
  Future<int> pendingCount();
}

/// Offline-first outbox flusher enforcing batch bounds (<=50), idempotency
/// deduplication, exponential backoff (2s -> 60s), and 4xx dead-letter quarantine.
final class OutboxSyncWorker {
  OutboxSyncWorker({
    required this.store,
    required this.transport,
    int maxBatchSize = 50,
    DateTime Function()? clock,
  }) : maxBatchSize = maxBatchSize.clamp(1, 50),
       _clock = clock ?? _utcNow;

  final OutboxStore store;
  final SyncTransport transport;
  final int maxBatchSize;
  final DateTime Function() _clock;

  static DateTime _utcNow() => DateTime.now().toUtc();

  Future<Result<int>> flushOnce() async {
    final now = _clock().toUtc();
    final batch = await store.pendingBatch(limit: maxBatchSize, now: now);
    if (batch.isEmpty) return const Ok<int>(0);

    final pushResult = await transport.pushBatch(batch);
    if (pushResult case Ok<Set<String>>(:final value)) {
      await store.acknowledge(value);
      return Ok<int>(value.length);
    }

    final failure = (pushResult as Err<Set<String>>).failure;

    // Never quarantine valid gym-floor sets on auth expiration or transient errors.
    if (_isRetryableOrAuth(failure)) {
      await _recordBatchBackoff(batch, now, failure);
      return Err<int>(failure);
    }

    // Permanent 4xx rejection on a single item quarantines immediately.
    if (batch.length == 1) {
      await store.quarantine(
        batch.single,
        errorMessage: failure.message,
        errorCode: failure.code,
        now: now,
      );
      return const Ok<int>(0);
    }

    // Isolate poisoned item(s) so valid queued operations keep syncing.
    var ackedTotal = 0;
    for (final op in batch) {
      final singleResult = await transport.pushBatch([op]);
      if (singleResult case Ok<Set<String>>(:final value)) {
        await store.acknowledge(value);
        ackedTotal += value.length;
        continue;
      }
      final singleFailure = (singleResult as Err<Set<String>>).failure;
      if (_isRetryableOrAuth(singleFailure)) {
        await _recordOpBackoff(op, now, singleFailure);
      } else {
        await store.quarantine(
          op,
          errorMessage: singleFailure.message,
          errorCode: singleFailure.code,
          now: now,
        );
      }
    }
    return Ok<int>(ackedTotal);
  }

  /// Drains pending operations in bounded <=50-op batches until empty or blocked.
  Future<Result<int>> drainAll({int maxRounds = 20}) async {
    var totalAcked = 0;
    for (var round = 0; round < maxRounds; round++) {
      final pending = await store.pendingBatch(
        limit: maxBatchSize,
        now: _clock().toUtc(),
      );
      if (pending.isEmpty) break;

      final result = await flushOnce();
      if (result case Err<int>(:final failure)) {
        return totalAcked > 0 ? Ok<int>(totalAcked) : Err<int>(failure);
      }
      totalAcked += (result as Ok<int>).value;
    }
    return Ok<int>(totalAcked);
  }

  bool _isRetryableOrAuth(AltisFailure failure) => switch (failure) {
    AuthorizationFailure() => true,
    SyncFailure(:final isRetryable) => isRetryable,
    ValidationFailure() || ConflictFailure() => false,
  };

  Future<void> _recordBatchBackoff(
    List<OutboxOperation> batch,
    DateTime now,
    AltisFailure failure,
  ) async {
    for (final op in batch) {
      await _recordOpBackoff(op, now, failure);
    }
  }

  Future<void> _recordOpBackoff(
    OutboxOperation op,
    DateTime now,
    AltisFailure failure,
  ) => store.recordFailure(
    op.idempotencyKey,
    nextRetryAt: now.add(SyncConflictResolver.nextRetryDelay(op.attempts + 1)),
    errorMessage: failure.message,
  );
}

/// Deterministic in-memory OutboxStore for unit and fault-injection testing.
final class InMemoryOutboxStore implements OutboxStore {
  final Map<String, OutboxOperation> _entries = <String, OutboxOperation>{};
  final Map<String, DateTime> _nextRetryAt = <String, DateTime>{};
  final List<DeadLetterEntry> _deadLetters = <DeadLetterEntry>[];

  int get length => _entries.length;

  @override
  Future<int> pendingCount() async => _entries.length;

  @override
  Future<List<DeadLetterEntry>> deadLetters() async =>
      List<DeadLetterEntry>.unmodifiable(_deadLetters);

  @override
  Future<void> enqueue(OutboxOperation operation) async {
    final existing = _entries[operation.idempotencyKey];
    if (existing == null ||
        !operation.clientUpdatedAt.isBefore(existing.clientUpdatedAt)) {
      _entries[operation.idempotencyKey] = operation;
      _nextRetryAt.remove(operation.idempotencyKey);
    }
  }

  @override
  Future<List<OutboxOperation>> pendingBatch({
    int limit = 50,
    DateTime? now,
  }) async {
    final cutoff = (now ?? DateTime.now().toUtc()).toUtc();
    final ordered =
        _entries.entries
            .where((entry) {
              final retryAt = _nextRetryAt[entry.key];
              return retryAt == null || !retryAt.isAfter(cutoff);
            })
            .map((e) => e.value)
            .toList()
          ..sort((a, b) => a.clientUpdatedAt.compareTo(b.clientUpdatedAt));
    return ordered.take(limit).toList(growable: false);
  }

  @override
  Future<void> acknowledge(Set<String> idempotencyKeys) async {
    for (final key in idempotencyKeys) {
      _entries.remove(key);
      _nextRetryAt.remove(key);
    }
  }

  @override
  Future<void> recordFailure(
    String idempotencyKey, {
    DateTime? nextRetryAt,
    String? errorMessage,
  }) async {
    final current = _entries[idempotencyKey];
    if (current != null) {
      _entries[idempotencyKey] = current.incrementAttempts();
      if (nextRetryAt != null) {
        _nextRetryAt[idempotencyKey] = nextRetryAt.toUtc();
      }
    }
  }

  @override
  Future<void> quarantine(
    OutboxOperation operation, {
    required String errorMessage,
    String? errorCode,
    DateTime? now,
  }) async {
    _entries.remove(operation.idempotencyKey);
    _nextRetryAt.remove(operation.idempotencyKey);
    _deadLetters.add(
      DeadLetterEntry(
        operation: operation.incrementAttempts(),
        errorMessage: errorMessage,
        errorCode: errorCode,
        quarantinedAt: (now ?? DateTime.now().toUtc()).toUtc(),
      ),
    );
  }
}
