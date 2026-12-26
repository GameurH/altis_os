import 'dart:convert';

import 'package:altis_auth/altis_auth.dart';
import 'package:altis_core/altis_core.dart';

import '../altis_sync.dart';

/// Supabase PostgREST RPC adapter calling `public.sync_push_batch(jsonb)`.
final class SupabaseSyncTransport implements SyncTransport {
  SupabaseSyncTransport({
    required this.config,
    required this.accessTokenProvider,
    SupabaseHttpTransport? transport,
  }) : _transport = transport ?? DartIoSupabaseHttpTransport();

  static const int maxBatchLimit = 50;

  final SupabaseEnvConfig config;
  final String? Function() accessTokenProvider;
  final SupabaseHttpTransport _transport;

  @override
  Future<Result<Set<String>>> pushBatch(List<OutboxOperation> batch) async {
    if (batch.isEmpty) return const Ok<Set<String>>(<String>{});
    if (batch.length > maxBatchLimit) {
      return const Err<Set<String>>(
        ValidationFailure(
          'sync_push_batch accepts at most 50 operations per request.',
          code: 'BATCH_TOO_LARGE',
        ),
      );
    }

    final token = accessTokenProvider();
    if (token == null || token.trim().isEmpty) {
      return const Err<Set<String>>(
        AuthorizationFailure(
          'Missing access token for sync_push_batch.',
          code: 'UNAUTHENTICATED',
        ),
      );
    }

    final operations = batch
        .map(
          (op) => <String, Object?>{
            'idempotency_key': op.idempotencyKey,
            'entity_type': outboxEntityTypeToWire(op.entityType),
            'client_updated_at': op.clientUpdatedAt.toUtc().toIso8601String(),
            'payload': op.payload,
          },
        )
        .toList(growable: false);

    final HttpResponseData response;
    try {
      response = await _transport.send(
        method: 'POST',
        uri: Uri.parse('${config.restUri}/rpc/sync_push_batch'),
        headers: <String, String>{
          'apikey': config.publishableKey,
          'authorization': 'Bearer $token',
          'content-type': 'application/json',
          'accept': 'application/json',
        },
        body: jsonEncode(<String, Object?>{'p_operations': operations}),
      );
    } on Exception catch (e) {
      return Err<Set<String>>(
        SyncFailure(
          'Network error during sync_push_batch: $e',
          code: 'NETWORK_ERROR',
        ),
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is! Map) {
          return const Err<Set<String>>(
            SyncFailure(
              'Expected JSON object from sync_push_batch.',
              code: 'INVALID_RESPONSE',
            ),
          );
        }
        final rawKeys = decoded['acked_keys'];
        if (rawKeys is! List) {
          return const Err<Set<String>>(
            SyncFailure(
              'Missing acked_keys array in sync_push_batch response.',
              code: 'INVALID_RESPONSE',
            ),
          );
        }
        return Ok<Set<String>>(rawKeys.whereType<String>().toSet());
      } on FormatException catch (e) {
        return Err<Set<String>>(
          SyncFailure('Invalid JSON from sync_push_batch: ${e.message}'),
        );
      }
    }

    return Err<Set<String>>(_mapHttpFailure(response));
  }
}

/// Incremental watermark delta puller caching published hydrated workouts, exercises,
/// and athlete benchmarks into [AltisLocalDatabase].
final class WatermarkDeltaPuller {
  WatermarkDeltaPuller({
    required this.database,
    required this.config,
    required this.accessTokenProvider,
    SupabaseHttpTransport? transport,
  }) : _transport = transport ?? DartIoSupabaseHttpTransport();

  /// PostgREST relational select pulling workout templates together with nested
  /// `workout_blocks`, `block_items`, and parent week/program metadata for offline execution.
  static const String hydratedWorkoutSelect =
      '*,workout_blocks(*,block_items(*)),'
      'program_weeks(id,program_id,week_number,phase_label,deload_factor,'
      'programs(id,category,title,status,requires_non_medical_ack,version))';

  final AltisLocalDatabase database;
  final SupabaseEnvConfig config;
  final String? Function() accessTokenProvider;
  final SupabaseHttpTransport _transport;

  Future<Result<int>> pullClubDeltas({
    required String clubId,
    required String athleteId,
  }) async {
    final token = accessTokenProvider();
    if (token == null || token.trim().isEmpty) {
      return const Err<int>(
        AuthorizationFailure(
          'Missing access token for delta pull.',
          code: 'UNAUTHENTICATED',
        ),
      );
    }

    final headers = <String, String>{
      'apikey': config.publishableKey,
      'authorization': 'Bearer $token',
      'accept': 'application/json',
    };

    var pulledCount = 0;

    final workoutRes = await _pullTable(
      tableName: 'workout_templates',
      clubId: clubId,
      cursorColumn: 'updated_at',
      selectClause: hydratedWorkoutSelect,
      extraFilter: 'club_id=eq.${Uri.encodeQueryComponent(clubId)}',
      headers: headers,
      onRow: (row) => database.upsertCachedWorkout(_normalizeWorkoutRow(row)),
    );
    if (workoutRes case Err<int>(:final failure)) return Err<int>(failure);
    pulledCount += (workoutRes as Ok<int>).value;

    final exerciseRes = await _pullTable(
      tableName: 'exercises',
      clubId: clubId,
      cursorColumn: 'updated_at',
      extraFilter:
          'or=(club_id.is.null,club_id.eq.${Uri.encodeQueryComponent(clubId)})',
      headers: headers,
      onRow: database.upsertCachedExercise,
    );
    if (exerciseRes case Err<int>(:final failure)) return Err<int>(failure);
    pulledCount += (exerciseRes as Ok<int>).value;

    final benchmarkRes = await _pullTable(
      tableName: 'athlete_benchmarks',
      watermarkKey: 'athlete_benchmarks:$athleteId',
      clubId: clubId,
      cursorColumn: 'measured_at',
      extraFilter:
          'club_id=eq.${Uri.encodeQueryComponent(clubId)}'
          '&athlete_id=eq.${Uri.encodeQueryComponent(athleteId)}',
      headers: headers,
      onRow: (row) => database.upsertBenchmark(AthleteBenchmark.fromJson(row)),
    );
    if (benchmarkRes case Err<int>(:final failure)) return Err<int>(failure);
    pulledCount += (benchmarkRes as Ok<int>).value;

    return Ok<int>(pulledCount);
  }

  /// Promotes nested `program_weeks.programs.category` to top-level `category`
  /// so `WorkoutTemplate.fromJson` resolves `requiresNonMedicalBoundary` offline.
  static Map<String, Object?> _normalizeWorkoutRow(Map<String, Object?> row) {
    if (row['category'] != null) return row;
    final week = row['program_weeks'];
    if (week is Map) {
      final program = week['programs'];
      if (program is Map) {
        final category = program['category'];
        if (category is String && category.isNotEmpty) {
          return <String, Object?>{...row, 'category': category};
        }
      }
    }
    return row;
  }

  Future<Result<int>> _pullTable({
    required String tableName,
    required String clubId,
    required String cursorColumn,
    required String extraFilter,
    required Map<String, String> headers,
    required Future<void> Function(Map<String, Object?> row) onRow,
    String selectClause = '*',
    String? watermarkKey,
  }) async {
    final resolvedWatermarkKey = watermarkKey ?? tableName;
    final lastWatermark = await database.getWatermark(
      resolvedWatermarkKey,
      clubId,
    );
    final queryParts = <String>[
      'select=$selectClause',
      extraFilter,
      if (lastWatermark != null)
        '$cursorColumn=gt.${Uri.encodeQueryComponent(lastWatermark.toUtc().toIso8601String())}',
      'order=$cursorColumn.asc',
    ];
    final uri = Uri.parse(
      '${config.restUri}/$tableName?${queryParts.join('&')}',
    );

    final HttpResponseData response;
    try {
      response = await _transport.send(
        method: 'GET',
        uri: uri,
        headers: headers,
      );
    } on Exception catch (e) {
      return Err<int>(SyncFailure('Network error pulling $tableName: $e'));
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      return Err<int>(_mapHttpFailure(response));
    }

    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! List) {
        return Err<int>(
          ValidationFailure('Expected JSON array pulling $tableName.'),
        );
      }

      DateTime? maxCursor = lastWatermark;
      await database.transaction(() async {
        for (final raw in decoded) {
          if (raw is! Map) {
            throw FormatException('Expected JSON object row in $tableName');
          }
          final row = raw.map((k, v) => MapEntry(k.toString(), v));
          await onRow(row);
          final cursorValue = row[cursorColumn];
          if (cursorValue is String) {
            final parsed = DateTime.parse(cursorValue).toUtc();
            if (maxCursor == null || parsed.isAfter(maxCursor!)) {
              maxCursor = parsed;
            }
          }
        }
        if (maxCursor != null && decoded.isNotEmpty) {
          await database.setWatermark(resolvedWatermarkKey, clubId, maxCursor!);
        }
      });

      return Ok<int>(decoded.length);
    } on FormatException catch (e) {
      return Err<int>(
        ValidationFailure('Invalid $tableName payload: ${e.message}'),
      );
    }
  }
}

AltisFailure _mapHttpFailure(HttpResponseData response) {
  final message =
      _extractMessage(response.body) ??
      'Sync request failed (${response.statusCode}).';
  final code = 'HTTP_${response.statusCode}';
  return switch (response.statusCode) {
    401 || 403 => AuthorizationFailure(message, code: code),
    409 => ConflictFailure(message, code: code),
    400 || 404 || 422 => ValidationFailure(message, code: code),
    408 || 429 => SyncFailure(message, code: code, isRetryable: true),
    _ when response.statusCode >= 500 => SyncFailure(
      message,
      code: code,
      isRetryable: true,
    ),
    _ => SyncFailure(message, code: code, isRetryable: false),
  };
}

String? _extractMessage(String body) {
  try {
    final decoded = jsonDecode(body);
    if (decoded is Map) {
      final msg = decoded['message'] ?? decoded['error'];
      if (msg is String && msg.isNotEmpty) return msg;
    }
  } on FormatException {
    return null;
  }
  return null;
}
