import 'dart:convert';
import 'dart:io';

import 'package:altis_core/altis_core.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';

/// Canonical wire name shared between SQLite `sync_outbox` and `public.sync_push_batch`.
String outboxEntityTypeToWire(OutboxEntityType type) => switch (type) {
  OutboxEntityType.workoutSession => 'workout_session',
  OutboxEntityType.setLog => 'set_log',
  OutboxEntityType.athleteBenchmark => 'athlete_benchmark',
};

OutboxEntityType outboxEntityTypeFromWire(String wire) => switch (wire) {
  'workout_session' => OutboxEntityType.workoutSession,
  'set_log' => OutboxEntityType.setLog,
  'athlete_benchmark' => OutboxEntityType.athleteBenchmark,
  _ => throw FormatException('Unknown OutboxEntityType wire value: $wire'),
};

/// Quarantined outbox row that suffered a permanent 4xx rejection and was moved
/// out of the hot retry queue so valid gym-floor sets keep syncing.
final class DeadLetterEntry {
  const DeadLetterEntry({
    required this.operation,
    required this.errorMessage,
    required this.quarantinedAt,
    this.errorCode,
  });

  final OutboxOperation operation;
  final String errorMessage;
  final String? errorCode;
  final DateTime quarantinedAt;
}

/// Offline-first Drift/SQLite database backing gym-floor execution, cached programs,
/// transactional `sync_outbox`, `sync_dead_letter`, and delta pull watermarks.
final class AltisLocalDatabase extends GeneratedDatabase {
  AltisLocalDatabase(super.executor, {bool isFileBacked = false})
    : _isFileBacked = isFileBacked;

  factory AltisLocalDatabase.inMemory() =>
      AltisLocalDatabase(NativeDatabase.memory());

  factory AltisLocalDatabase.file(File file) =>
      AltisLocalDatabase(NativeDatabase(file), isFileBacked: true);

  final bool _isFileBacked;

  @override
  int get schemaVersion => 1;

  @override
  Iterable<TableInfo<Table, Object?>> get allTables => const [];

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await customStatement('''
        CREATE TABLE IF NOT EXISTS cached_workouts (
          id TEXT PRIMARY KEY,
          club_id TEXT NOT NULL,
          program_week_id TEXT,
          title TEXT NOT NULL,
          payload_json TEXT NOT NULL,
          updated_at TEXT NOT NULL
        );
      ''');
      await customStatement('''
        CREATE INDEX IF NOT EXISTS cached_workouts_club_updated_idx
        ON cached_workouts (club_id, updated_at);
      ''');

      await customStatement('''
        CREATE TABLE IF NOT EXISTS cached_exercises (
          id TEXT PRIMARY KEY,
          club_id TEXT,
          name TEXT NOT NULL,
          movement_pattern TEXT NOT NULL,
          payload_json TEXT NOT NULL,
          updated_at TEXT NOT NULL
        );
      ''');
      await customStatement('''
        CREATE INDEX IF NOT EXISTS cached_exercises_club_updated_idx
        ON cached_exercises (club_id, updated_at);
      ''');

      await customStatement('''
        CREATE TABLE IF NOT EXISTS cached_benchmarks (
          id TEXT PRIMARY KEY,
          club_id TEXT NOT NULL,
          athlete_id TEXT NOT NULL,
          exercise_id TEXT NOT NULL,
          metric_key TEXT NOT NULL,
          value REAL NOT NULL,
          unit TEXT NOT NULL,
          measured_at TEXT NOT NULL,
          source_session_id TEXT
        );
      ''');
      await customStatement('''
        CREATE INDEX IF NOT EXISTS cached_benchmarks_lookup_idx
        ON cached_benchmarks (athlete_id, exercise_id, metric_key, measured_at DESC);
      ''');

      await customStatement('''
        CREATE TABLE IF NOT EXISTS local_workout_sessions (
          id TEXT PRIMARY KEY,
          club_id TEXT NOT NULL,
          group_id TEXT NOT NULL,
          athlete_id TEXT NOT NULL,
          workout_template_id TEXT,
          scheduled_for TEXT NOT NULL,
          selected_tier TEXT NOT NULL,
          status TEXT NOT NULL,
          payload_json TEXT NOT NULL,
          client_updated_at TEXT NOT NULL
        );
      ''');
      await customStatement('''
        CREATE INDEX IF NOT EXISTS local_workout_sessions_club_ath_idx
        ON local_workout_sessions (club_id, athlete_id, scheduled_for DESC);
      ''');

      await customStatement('''
        CREATE TABLE IF NOT EXISTS local_set_logs (
          id TEXT PRIMARY KEY,
          club_id TEXT NOT NULL,
          workout_session_id TEXT NOT NULL,
          workout_block_id TEXT,
          block_item_id TEXT,
          exercise_id TEXT NOT NULL,
          set_index INTEGER NOT NULL,
          result_type TEXT NOT NULL,
          metrics_json TEXT NOT NULL,
          is_pr INTEGER NOT NULL DEFAULT 0,
          idempotency_key TEXT NOT NULL UNIQUE,
          completed_at TEXT NOT NULL,
          client_updated_at TEXT NOT NULL,
          deleted_at TEXT
        );
      ''');
      await customStatement('''
        CREATE INDEX IF NOT EXISTS local_set_logs_session_idx
        ON local_set_logs (workout_session_id, set_index);
      ''');

      await customStatement('''
        CREATE TABLE IF NOT EXISTS sync_outbox (
          idempotency_key TEXT PRIMARY KEY,
          id TEXT NOT NULL,
          club_id TEXT NOT NULL,
          entity_type TEXT NOT NULL,
          entity_id TEXT NOT NULL,
          payload_json TEXT NOT NULL,
          client_updated_at TEXT NOT NULL,
          attempts INTEGER NOT NULL DEFAULT 0,
          next_retry_at TEXT,
          last_error TEXT
        );
      ''');
      await customStatement('''
        CREATE INDEX IF NOT EXISTS sync_outbox_ready_idx
        ON sync_outbox (next_retry_at, client_updated_at);
      ''');

      await customStatement('''
        CREATE TABLE IF NOT EXISTS sync_dead_letter (
          idempotency_key TEXT PRIMARY KEY,
          id TEXT NOT NULL,
          club_id TEXT NOT NULL,
          entity_type TEXT NOT NULL,
          entity_id TEXT NOT NULL,
          payload_json TEXT NOT NULL,
          client_updated_at TEXT NOT NULL,
          attempts INTEGER NOT NULL,
          error_code TEXT,
          error_message TEXT NOT NULL,
          quarantined_at TEXT NOT NULL
        );
      ''');

      await customStatement('''
        CREATE TABLE IF NOT EXISTS sync_watermarks (
          table_name TEXT NOT NULL,
          club_id TEXT NOT NULL,
          last_pulled_at TEXT NOT NULL,
          PRIMARY KEY (table_name, club_id)
        );
      ''');
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON;');
      if (_isFileBacked) {
        await customStatement('PRAGMA journal_mode = WAL;');
      }
    },
  );

  // -------------------------------------------------------------------------
  // Cached Programs, Exercises & Benchmarks
  // -------------------------------------------------------------------------
  Future<void> upsertCachedWorkout(Map<String, Object?> row) async {
    final id = _reqNonEmptyString(row, 'id');
    final clubId = _reqNonEmptyString(row, 'club_id');
    final rawWeekId = row['program_week_id'];
    if (rawWeekId != null && rawWeekId is! String) {
      throw const FormatException('Invalid string key "program_week_id"');
    }
    final weekId = rawWeekId as String?;
    final rawTitle = row['title'];
    final title = rawTitle is String ? rawTitle : '';
    final updatedAt = _normalizeUtcIso(_reqNonEmptyString(row, 'updated_at'));
    await customStatement(
      '''
      INSERT INTO cached_workouts (id, club_id, program_week_id, title, payload_json, updated_at)
      VALUES (?, ?, ?, ?, ?, ?)
      ON CONFLICT(id) DO UPDATE SET
        club_id = excluded.club_id,
        program_week_id = excluded.program_week_id,
        title = excluded.title,
        payload_json = excluded.payload_json,
        updated_at = excluded.updated_at
      WHERE excluded.updated_at >= cached_workouts.updated_at
      ''',
      [id, clubId, weekId, title, jsonEncode(row), updatedAt],
    );
  }

  Future<List<Map<String, Object?>>> getCachedWorkouts(String clubId) async {
    final rows = await customSelect(
      'SELECT payload_json FROM cached_workouts WHERE club_id = ? ORDER BY updated_at DESC',
      variables: [Variable.withString(clubId)],
    ).get();
    return rows.map((r) => _decodeMap(r.read<String>('payload_json'))).toList();
  }

  /// Decodes cached hydrated `workout_templates` (including nested blocks,
  /// items, scaling variants, and normalized program category) for offline execution.
  Future<List<WorkoutTemplate>> getCachedWorkoutTemplates(String clubId) async {
    final rows = await getCachedWorkouts(clubId);
    return rows.map(WorkoutTemplate.fromJson).toList(growable: false);
  }

  Future<void> upsertCachedExercise(Map<String, Object?> row) async {
    final id = _reqNonEmptyString(row, 'id');
    final rawClubId = row['club_id'];
    if (rawClubId != null && rawClubId is! String) {
      throw const FormatException('Invalid string key "club_id"');
    }
    final clubId = rawClubId as String?;
    final rawName = row['name'];
    final name = rawName is String ? rawName : '';
    final rawPattern = row['movement_pattern'];
    final pattern = rawPattern is String ? rawPattern : '';
    final updatedAt = _normalizeUtcIso(_reqNonEmptyString(row, 'updated_at'));
    await customStatement(
      '''
      INSERT INTO cached_exercises (id, club_id, name, movement_pattern, payload_json, updated_at)
      VALUES (?, ?, ?, ?, ?, ?)
      ON CONFLICT(id) DO UPDATE SET
        club_id = excluded.club_id,
        name = excluded.name,
        movement_pattern = excluded.movement_pattern,
        payload_json = excluded.payload_json,
        updated_at = excluded.updated_at
      WHERE excluded.updated_at >= cached_exercises.updated_at
      ''',
      [id, clubId, name, pattern, jsonEncode(row), updatedAt],
    );
  }

  Future<List<Map<String, Object?>>> getCachedExercises({
    String? clubId,
  }) async {
    final rows = clubId == null
        ? await customSelect(
            'SELECT payload_json FROM cached_exercises ORDER BY name ASC',
          ).get()
        : await customSelect(
            'SELECT payload_json FROM cached_exercises WHERE club_id IS NULL OR club_id = ? ORDER BY name ASC',
            variables: [Variable.withString(clubId)],
          ).get();
    return rows.map((r) => _decodeMap(r.read<String>('payload_json'))).toList();
  }

  Future<void> upsertBenchmark(AthleteBenchmark benchmark) async {
    await customStatement(
      '''
      INSERT INTO cached_benchmarks (
        id, club_id, athlete_id, exercise_id, metric_key, value, unit, measured_at, source_session_id
      )
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
      ON CONFLICT(id) DO UPDATE SET
        metric_key = excluded.metric_key,
        value = excluded.value,
        unit = excluded.unit,
        measured_at = excluded.measured_at,
        source_session_id = excluded.source_session_id
      WHERE excluded.measured_at >= cached_benchmarks.measured_at
      ''',
      [
        benchmark.id,
        benchmark.clubId,
        benchmark.athleteId,
        benchmark.exerciseId,
        benchmark.metricKey,
        benchmark.value,
        benchmark.unit,
        benchmark.measuredAt.toUtc().toIso8601String(),
        benchmark.sourceSessionId,
      ],
    );
  }

  Future<List<AthleteBenchmark>> getBenchmarks({
    required String athleteId,
    String? exerciseId,
  }) async {
    final rows = exerciseId == null
        ? await customSelect(
            'SELECT * FROM cached_benchmarks WHERE athlete_id = ? ORDER BY measured_at DESC',
            variables: [Variable.withString(athleteId)],
          ).get()
        : await customSelect(
            'SELECT * FROM cached_benchmarks WHERE athlete_id = ? AND exercise_id = ? ORDER BY measured_at DESC',
            variables: [
              Variable.withString(athleteId),
              Variable.withString(exerciseId),
            ],
          ).get();
    return rows
        .map(
          (r) => AthleteBenchmark(
            id: r.read<String>('id'),
            clubId: r.read<String>('club_id'),
            athleteId: r.read<String>('athlete_id'),
            exerciseId: r.read<String>('exercise_id'),
            metricKey: r.read<String>('metric_key'),
            value: r.read<double>('value'),
            unit: r.read<String>('unit'),
            measuredAt: DateTime.parse(r.read<String>('measured_at')).toUtc(),
            sourceSessionId: r.readNullable<String>('source_session_id'),
          ),
        )
        .toList();
  }

  // -------------------------------------------------------------------------
  // Local Execution Entities (Sessions & Set Logs)
  // -------------------------------------------------------------------------
  Future<void> upsertWorkoutSession(WorkoutSession incoming) async {
    final existing = await getWorkoutSession(incoming.id);
    final WorkoutSession effective;
    if (existing == null) {
      effective = incoming;
    } else if (incoming.clientUpdatedAt.isBefore(existing.clientUpdatedAt)) {
      return;
    } else {
      final resolvedStatus = SyncConflictResolver.resolveSessionStatus(
        current: existing.status,
        incoming: incoming.status,
      );
      effective = WorkoutSession(
        id: incoming.id,
        clubId: incoming.clubId,
        groupId: incoming.groupId,
        athleteId: incoming.athleteId,
        workoutTemplateId:
            incoming.workoutTemplateId ?? existing.workoutTemplateId,
        scheduledFor: incoming.scheduledFor,
        selectedTier: incoming.selectedTier,
        startedAt: existing.startedAt,
        completedAt: existing.completedAt ?? incoming.completedAt,
        status: resolvedStatus,
        readinessScore: incoming.readinessScore ?? existing.readinessScore,
        sorenessScore: incoming.sorenessScore ?? existing.sorenessScore,
        sessionRpe: incoming.sessionRpe ?? existing.sessionRpe,
        athleteNotes: incoming.athleteNotes.isNotEmpty
            ? incoming.athleteNotes
            : existing.athleteNotes,
        clientUpdatedAt: incoming.clientUpdatedAt,
      );
    }

    await customStatement(
      '''
      INSERT INTO local_workout_sessions (
        id, club_id, group_id, athlete_id, workout_template_id, scheduled_for,
        selected_tier, status, payload_json, client_updated_at
      )
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ON CONFLICT(id) DO UPDATE SET
        selected_tier = excluded.selected_tier,
        status = excluded.status,
        payload_json = excluded.payload_json,
        client_updated_at = excluded.client_updated_at
      ''',
      [
        effective.id,
        effective.clubId,
        effective.groupId,
        effective.athleteId,
        effective.workoutTemplateId,
        effective.scheduledFor,
        effective.selectedTier.wireValue,
        effective.status.wireValue,
        jsonEncode(effective.toJson()),
        effective.clientUpdatedAt.toUtc().toIso8601String(),
      ],
    );
  }

  Future<WorkoutSession?> getWorkoutSession(String id) async {
    final row = await customSelect(
      'SELECT payload_json FROM local_workout_sessions WHERE id = ? LIMIT 1',
      variables: [Variable.withString(id)],
    ).getSingleOrNull();
    if (row == null) return null;
    return WorkoutSession.fromJson(
      _decodeMap(row.read<String>('payload_json')),
    );
  }

  Future<void> upsertSetLog(SetLog log) async {
    await customStatement(
      '''
      INSERT INTO local_set_logs (
        id, club_id, workout_session_id, workout_block_id, block_item_id,
        exercise_id, set_index, result_type, metrics_json, is_pr,
        idempotency_key, completed_at, client_updated_at, deleted_at
      )
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ON CONFLICT(idempotency_key) DO UPDATE SET
        metrics_json = excluded.metrics_json,
        is_pr = excluded.is_pr,
        deleted_at = excluded.deleted_at,
        client_updated_at = excluded.client_updated_at
      WHERE excluded.client_updated_at >= local_set_logs.client_updated_at
      ''',
      [
        log.id,
        log.clubId,
        log.workoutSessionId,
        log.workoutBlockId,
        log.blockItemId,
        log.exerciseId,
        log.setIndex,
        log.result.resultType,
        jsonEncode(log.result.toJson()),
        log.isPr ? 1 : 0,
        log.idempotencyKey,
        log.completedAt.toUtc().toIso8601String(),
        log.clientUpdatedAt.toUtc().toIso8601String(),
        log.deletedAt?.toUtc().toIso8601String(),
      ],
    );
  }

  Future<List<SetLog>> getSetLogsForSession(String sessionId) async {
    final rows = await customSelect(
      'SELECT * FROM local_set_logs WHERE workout_session_id = ? AND deleted_at IS NULL ORDER BY set_index ASC, completed_at ASC',
      variables: [Variable.withString(sessionId)],
    ).get();
    return rows
        .map(
          (r) => SetLog(
            id: r.read<String>('id'),
            clubId: r.read<String>('club_id'),
            workoutSessionId: r.read<String>('workout_session_id'),
            workoutBlockId: r.readNullable<String>('workout_block_id'),
            blockItemId: r.readNullable<String>('block_item_id'),
            exerciseId: r.read<String>('exercise_id'),
            setIndex: r.read<int>('set_index'),
            result: MetricResult.fromJson(
              r.read<String>('result_type'),
              _decodeMap(r.read<String>('metrics_json')),
            ),
            isPr: r.read<int>('is_pr') == 1,
            idempotencyKey: r.read<String>('idempotency_key'),
            completedAt: DateTime.parse(r.read<String>('completed_at')).toUtc(),
            clientUpdatedAt: DateTime.parse(
              r.read<String>('client_updated_at'),
            ).toUtc(),
            deletedAt: r.readNullable<String>('deleted_at') == null
                ? null
                : DateTime.parse(r.readNullable<String>('deleted_at')!).toUtc(),
          ),
        )
        .toList();
  }

  // -------------------------------------------------------------------------
  // Atomic Local-Write-First Transactions (Entity + sync_outbox)
  // -------------------------------------------------------------------------
  Future<void> saveSetLogAndEnqueue(SetLog log) => transaction(() async {
    await upsertSetLog(log);
    await enqueueOutboxRow(
      OutboxOperation(
        id: log.id,
        clubId: log.clubId,
        entityType: OutboxEntityType.setLog,
        entityId: log.id,
        idempotencyKey: log.idempotencyKey,
        payload: log.toJson(),
        clientUpdatedAt: log.clientUpdatedAt,
      ),
    );
  });

  Future<void> saveSessionAndEnqueue(
    WorkoutSession session, {
    String? idempotencyKey,
  }) => transaction(() async {
    await upsertWorkoutSession(session);
    final effective = await getWorkoutSession(session.id) ?? session;
    await enqueueOutboxRow(
      OutboxOperation(
        id: UuidV7.generate(now: session.clientUpdatedAt),
        clubId: effective.clubId,
        entityType: OutboxEntityType.workoutSession,
        entityId: effective.id,
        idempotencyKey: idempotencyKey ?? 'session:${effective.id}',
        payload: effective.toJson(),
        clientUpdatedAt: effective.clientUpdatedAt,
      ),
    );
  });

  Future<void> saveBenchmarkAndEnqueue(
    AthleteBenchmark benchmark, {
    String? idempotencyKey,
  }) => transaction(() async {
    await upsertBenchmark(benchmark);
    await enqueueOutboxRow(
      OutboxOperation(
        id: UuidV7.generate(now: benchmark.measuredAt),
        clubId: benchmark.clubId,
        entityType: OutboxEntityType.athleteBenchmark,
        entityId: benchmark.id,
        idempotencyKey: idempotencyKey ?? 'benchmark:${benchmark.id}',
        payload: benchmark.toJson(),
        clientUpdatedAt: benchmark.measuredAt,
      ),
    );
  });

  // -------------------------------------------------------------------------
  // Outbox, Dead-Letter & Watermark Helpers
  // -------------------------------------------------------------------------
  Future<void> enqueueOutboxRow(OutboxOperation operation) async {
    await customStatement(
      '''
      INSERT INTO sync_outbox (
        idempotency_key, id, club_id, entity_type, entity_id,
        payload_json, client_updated_at, attempts, next_retry_at, last_error
      )
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, NULL, NULL)
      ON CONFLICT(idempotency_key) DO UPDATE SET
        id = excluded.id,
        payload_json = excluded.payload_json,
        client_updated_at = excluded.client_updated_at,
        next_retry_at = NULL
      WHERE excluded.client_updated_at >= sync_outbox.client_updated_at
      ''',
      [
        operation.idempotencyKey,
        operation.id,
        operation.clubId,
        outboxEntityTypeToWire(operation.entityType),
        operation.entityId,
        jsonEncode(operation.payload),
        operation.clientUpdatedAt.toUtc().toIso8601String(),
        operation.attempts,
      ],
    );
  }

  Future<List<OutboxOperation>> readPendingOutboxRows({
    int limit = 50,
    DateTime? now,
  }) async {
    final cutoff = (now ?? DateTime.now().toUtc()).toUtc().toIso8601String();
    final rows = await customSelect(
      '''
      SELECT * FROM sync_outbox
      WHERE next_retry_at IS NULL OR next_retry_at <= ?
      ORDER BY client_updated_at ASC, idempotency_key ASC
      LIMIT ?
      ''',
      variables: [Variable.withString(cutoff), Variable.withInt(limit)],
    ).get();
    return rows.map(_rowToOutboxOperation).toList(growable: false);
  }

  Future<void> deleteOutboxKeys(Set<String> idempotencyKeys) async {
    if (idempotencyKeys.isEmpty) return;
    await transaction(() async {
      for (final key in idempotencyKeys) {
        await customStatement(
          'DELETE FROM sync_outbox WHERE idempotency_key = ?',
          [key],
        );
      }
    });
  }

  Future<void> recordOutboxFailure(
    String idempotencyKey, {
    DateTime? nextRetryAt,
    String? errorMessage,
  }) async {
    await customStatement(
      '''
      UPDATE sync_outbox
      SET attempts = attempts + 1,
          next_retry_at = ?,
          last_error = ?
      WHERE idempotency_key = ?
      ''',
      [nextRetryAt?.toUtc().toIso8601String(), errorMessage, idempotencyKey],
    );
  }

  Future<void> moveOutboxToDeadLetter(
    OutboxOperation operation, {
    required String errorMessage,
    String? errorCode,
    DateTime? now,
  }) => transaction(() async {
    final quarantinedAt = (now ?? DateTime.now().toUtc())
        .toUtc()
        .toIso8601String();
    await customStatement(
      '''
      INSERT INTO sync_dead_letter (
        idempotency_key, id, club_id, entity_type, entity_id,
        payload_json, client_updated_at, attempts, error_code, error_message, quarantined_at
      )
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ON CONFLICT(idempotency_key) DO UPDATE SET
        attempts = excluded.attempts,
        error_code = excluded.error_code,
        error_message = excluded.error_message,
        quarantined_at = excluded.quarantined_at
      ''',
      [
        operation.idempotencyKey,
        operation.id,
        operation.clubId,
        outboxEntityTypeToWire(operation.entityType),
        operation.entityId,
        jsonEncode(operation.payload),
        operation.clientUpdatedAt.toUtc().toIso8601String(),
        operation.attempts + 1,
        errorCode,
        errorMessage,
        quarantinedAt,
      ],
    );
    await customStatement('DELETE FROM sync_outbox WHERE idempotency_key = ?', [
      operation.idempotencyKey,
    ]);
  });

  Future<List<DeadLetterEntry>> readDeadLetterRows() async {
    final rows = await customSelect(
      'SELECT * FROM sync_dead_letter ORDER BY quarantined_at DESC',
    ).get();
    return rows
        .map(
          (r) => DeadLetterEntry(
            operation: _rowToOutboxOperation(r),
            errorCode: r.readNullable<String>('error_code'),
            errorMessage: r.read<String>('error_message'),
            quarantinedAt: DateTime.parse(
              r.read<String>('quarantined_at'),
            ).toUtc(),
          ),
        )
        .toList(growable: false);
  }

  Future<int> countPendingOutbox() async {
    final row = await customSelect(
      'SELECT COUNT(*) AS cnt FROM sync_outbox',
    ).getSingle();
    return row.read<int>('cnt');
  }

  Future<DateTime?> getWatermark(String tableName, String clubId) async {
    final row = await customSelect(
      'SELECT last_pulled_at FROM sync_watermarks WHERE table_name = ? AND club_id = ? LIMIT 1',
      variables: [Variable.withString(tableName), Variable.withString(clubId)],
    ).getSingleOrNull();
    if (row == null) return null;
    return DateTime.parse(row.read<String>('last_pulled_at')).toUtc();
  }

  Future<void> setWatermark(
    String tableName,
    String clubId,
    DateTime watermark,
  ) async {
    await customStatement(
      '''
      INSERT INTO sync_watermarks (table_name, club_id, last_pulled_at)
      VALUES (?, ?, ?)
      ON CONFLICT(table_name, club_id) DO UPDATE SET
        last_pulled_at = excluded.last_pulled_at
      WHERE excluded.last_pulled_at > sync_watermarks.last_pulled_at
      ''',
      [tableName, clubId, _formatFixedUtcIso(watermark)],
    );
  }

  OutboxOperation _rowToOutboxOperation(QueryRow r) => OutboxOperation(
    id: r.read<String>('id'),
    clubId: r.read<String>('club_id'),
    entityType: outboxEntityTypeFromWire(r.read<String>('entity_type')),
    entityId: r.read<String>('entity_id'),
    idempotencyKey: r.read<String>('idempotency_key'),
    payload: _decodeMap(r.read<String>('payload_json')),
    clientUpdatedAt: DateTime.parse(
      r.read<String>('client_updated_at'),
    ).toUtc(),
    attempts: r.read<int>('attempts'),
  );
}

Map<String, Object?> _decodeMap(String raw) {
  final decoded = jsonDecode(raw);
  if (decoded is! Map) {
    throw const FormatException('Expected JSON object stored in SQLite');
  }
  return decoded.map((key, value) => MapEntry(key.toString(), value));
}

String _reqNonEmptyString(Map<String, Object?> row, String key) {
  final value = row[key];
  if (value is String && value.trim().isNotEmpty) return value;
  throw FormatException('Missing or invalid string key "$key"');
}

/// Formats UTC [DateTime] with fixed-width 6-digit fractional seconds so SQLite
/// lexicographic TEXT comparisons preserve true chronological ordering.
String _formatFixedUtcIso(DateTime value) {
  final utc = value.toUtc();
  final y = utc.year.toString().padLeft(4, '0');
  final mo = utc.month.toString().padLeft(2, '0');
  final d = utc.day.toString().padLeft(2, '0');
  final h = utc.hour.toString().padLeft(2, '0');
  final mi = utc.minute.toString().padLeft(2, '0');
  final s = utc.second.toString().padLeft(2, '0');
  final micros = (utc.millisecond * 1000 + utc.microsecond).toString().padLeft(
    6,
    '0',
  );
  return '$y-$mo-${d}T$h:$mi:$s.${micros}Z';
}

String _normalizeUtcIso(String raw) {
  final parsed = DateTime.tryParse(raw);
  if (parsed == null) {
    throw FormatException('Invalid ISO-8601 timestamp: $raw');
  }
  return _formatFixedUtcIso(parsed);
}
