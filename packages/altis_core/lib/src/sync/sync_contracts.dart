import 'dart:math';

import 'package:meta/meta.dart';

import '../domain/enums.dart';

/// Pure-Dart RFC 9562 UUIDv7 generator for offline-created primary keys with
/// monotonic time-ordering (avoids Postgres B-tree index fragmentation).
abstract final class UuidV7 {
  static final Random _random = Random.secure();

  static String generate({DateTime? now}) {
    final ms = (now ?? DateTime.now().toUtc()).millisecondsSinceEpoch;
    final bytes = List<int>.filled(16, 0);

    // 48-bit big-endian Unix timestamp in milliseconds
    bytes[0] = (ms >> 40) & 0xff;
    bytes[1] = (ms >> 32) & 0xff;
    bytes[2] = (ms >> 24) & 0xff;
    bytes[3] = (ms >> 16) & 0xff;
    bytes[4] = (ms >> 8) & 0xff;
    bytes[5] = ms & 0xff;

    for (var i = 6; i < 16; i++) {
      bytes[i] = _random.nextInt(256);
    }

    // Version 7 (0111) and RFC 4122/9562 variant (10xx)
    bytes[6] = (bytes[6] & 0x0f) | 0x70;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;

    String hex(int b) => b.toRadixString(16).padLeft(2, '0');
    final h = bytes.map(hex).join();
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-'
        '${h.substring(16, 20)}-${h.substring(20, 32)}';
  }
}

enum OutboxEntityType { workoutSession, setLog, athleteBenchmark }

/// Atomic offline mutation queued in Drift `sync_outbox` for idempotent push.
@immutable
final class OutboxOperation {
  const OutboxOperation({
    required this.id,
    required this.clubId,
    required this.entityType,
    required this.entityId,
    required this.idempotencyKey,
    required this.payload,
    required this.clientUpdatedAt,
    this.attempts = 0,
  });

  final String id;
  final String clubId;
  final OutboxEntityType entityType;
  final String entityId;
  final String idempotencyKey;
  final Map<String, Object?> payload;
  final DateTime clientUpdatedAt;
  final int attempts;

  OutboxOperation incrementAttempts() => OutboxOperation(
    id: id,
    clubId: clubId,
    entityType: entityType,
    entityId: entityId,
    idempotencyKey: idempotencyKey,
    payload: payload,
    clientUpdatedAt: clientUpdatedAt,
    attempts: attempts + 1,
  );
}

/// Deterministic conflict resolver enforcing monotonic session transitions.
abstract final class SyncConflictResolver {
  static SessionStatus resolveSessionStatus({
    required SessionStatus current,
    required SessionStatus incoming,
  }) => current.canTransitionTo(incoming) ? incoming : current;

  /// Exponential backoff capped at 60 seconds for retryable sync errors.
  static Duration nextRetryDelay(int attempt) {
    final seconds = min(60, 1 << min(attempt, 6));
    return Duration(seconds: seconds);
  }
}
