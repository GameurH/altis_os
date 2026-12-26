import 'package:altis_core/altis_core.dart';

import '../altis_sync.dart';

/// Optional atomic local-write-first interface implemented by [DriftOutboxStore].
abstract interface class LocalExecutionStore {
  Future<void> saveSetLogAtomic(SetLog log);
  Future<void> saveSessionAtomic(
    WorkoutSession session, {
    String? idempotencyKey,
  });
  Future<void> saveBenchmarkAtomic(
    AthleteBenchmark benchmark, {
    String? idempotencyKey,
  });
}

/// Production [OutboxStore] backed by Drift/SQLite [AltisLocalDatabase].
final class DriftOutboxStore implements OutboxStore, LocalExecutionStore {
  DriftOutboxStore(this.database);

  final AltisLocalDatabase database;

  @override
  Future<void> enqueue(OutboxOperation operation) =>
      database.enqueueOutboxRow(operation);

  @override
  Future<List<OutboxOperation>> pendingBatch({int limit = 50, DateTime? now}) =>
      database.readPendingOutboxRows(limit: limit, now: now);

  @override
  Future<void> acknowledge(Set<String> idempotencyKeys) =>
      database.deleteOutboxKeys(idempotencyKeys);

  @override
  Future<void> recordFailure(
    String idempotencyKey, {
    DateTime? nextRetryAt,
    String? errorMessage,
  }) => database.recordOutboxFailure(
    idempotencyKey,
    nextRetryAt: nextRetryAt,
    errorMessage: errorMessage,
  );

  @override
  Future<void> quarantine(
    OutboxOperation operation, {
    required String errorMessage,
    String? errorCode,
    DateTime? now,
  }) => database.moveOutboxToDeadLetter(
    operation,
    errorMessage: errorMessage,
    errorCode: errorCode,
    now: now,
  );

  @override
  Future<List<DeadLetterEntry>> deadLetters() => database.readDeadLetterRows();

  @override
  Future<int> pendingCount() => database.countPendingOutbox();

  @override
  Future<void> saveSetLogAtomic(SetLog log) =>
      database.saveSetLogAndEnqueue(log);

  @override
  Future<void> saveSessionAtomic(
    WorkoutSession session, {
    String? idempotencyKey,
  }) => database.saveSessionAndEnqueue(session, idempotencyKey: idempotencyKey);

  @override
  Future<void> saveBenchmarkAtomic(
    AthleteBenchmark benchmark, {
    String? idempotencyKey,
  }) => database.saveBenchmarkAndEnqueue(
    benchmark,
    idempotencyKey: idempotencyKey,
  );
}
