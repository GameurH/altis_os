import 'dart:convert';
import 'dart:io';

import 'package:altis_auth/altis_auth.dart';
import 'package:altis_core/altis_core.dart';
import 'package:altis_session/altis_session.dart';
import 'package:altis_sync/altis_sync.dart';
import 'package:test/test.dart';

// Deterministic UUIDs matching `supabase/seed.sql` (Apex Hybrid Athletic Club).
const _clubId = '01940000-0000-7000-8000-000000000001';
const _groupId = '01940000-0000-7000-8000-000000000101';
const _templateId = '01940000-0000-7000-8000-000000002201';
const _blockStrengthId = '01940000-0000-7000-8000-000000002301';
const _blockEmomId = '01940000-0000-7000-8000-000000002302';
const _blockMobilityId = '01940000-0000-7000-8000-000000002303';
const _itemStrengthId = '01940000-0000-7000-8000-000000002401';
const _itemEmomId = '01940000-0000-7000-8000-000000002402';
const _itemMobilityId = '01940000-0000-7000-8000-000000002403';
const _exerciseSquatId = '01940000-0000-7000-8000-000000001001';
const _exerciseRowId = '01940000-0000-7000-8000-000000001002';
const _exerciseMobilityId = '01940000-0000-7000-8000-000000001004';

/// In-process PostgREST/RLS simulator used when live Supabase env vars are absent.
final class _InProcessSupabaseSimulator implements SupabaseHttpTransport {
  _InProcessSupabaseSimulator({
    required this.athleteJwt,
    required this.athleteId,
    required this.otherClubJwt,
  });

  final String athleteJwt;
  final String athleteId;
  final String otherClubJwt;

  final Map<String, Map<String, Object?>> _sessions = {};
  final Map<String, Map<String, Object?>> _setLogsByIdempotency = {};

  @override
  Future<HttpResponseData> send({
    required String method,
    required Uri uri,
    required Map<String, String> headers,
    String? body,
  }) async {
    final auth = headers['authorization'] ?? '';
    final isApexAthlete = auth == 'Bearer $athleteJwt';
    final isOtherClub = auth == 'Bearer $otherClubJwt';
    if (!isApexAthlete && !isOtherClub) {
      return const HttpResponseData(statusCode: 401, body: '{"error":"401"}');
    }

    if (method == 'POST' && uri.path.endsWith('/rpc/sync_push_batch')) {
      final decoded = jsonDecode(body!) as Map<String, Object?>;
      final ops = (decoded['p_operations']! as List<Object?>)
          .cast<Map<String, Object?>>();
      final acked = <String>[];
      for (final op in ops) {
        final key = op['idempotency_key']! as String;
        final type = op['entity_type']! as String;
        final payload = (op['payload']! as Map<String, Object?>);
        if (type == 'workout_session') {
          final id = payload['id']! as String;
          _sessions[id] = {...payload, 'athlete_id': athleteId};
          acked.add(key);
        } else if (type == 'set_log') {
          // Deduplicate on idempotency_key (mirrors Postgres ON CONFLICT).
          _setLogsByIdempotency[key] = payload;
          acked.add(key);
        }
      }
      return HttpResponseData(
        statusCode: 200,
        body: jsonEncode({'acked_keys': acked}),
      );
    }

    if (method == 'GET' && uri.path.endsWith('/set_logs')) {
      final sessionFilter = uri.queryParameters['workout_session_id'];
      final sessionId = sessionFilter?.replaceFirst('eq.', '');
      // Enforce RLS: other-club JWT sees zero rows from Apex Hybrid Club.
      if (isOtherClub) {
        return const HttpResponseData(statusCode: 200, body: '[]');
      }
      final rows = _setLogsByIdempotency.values
          .where((row) => row['workout_session_id'] == sessionId)
          .map(
            (row) => {
              'id': row['id'],
              'idempotency_key': row['idempotency_key'],
              'result_type': row['result_type'],
            },
          )
          .toList();
      return HttpResponseData(statusCode: 200, body: jsonEncode(rows));
    }

    return const HttpResponseData(statusCode: 404, body: '{}');
  }
}

void main() {
  test(
    'Offline hybrid workout replays twice with 0 duplicate set_logs and 0 cross-club reads',
    () async {
      final env = Platform.environment;
      final envUrl = env['SUPABASE_URL'];
      final envKey = env['SUPABASE_PUBLISHABLE_KEY'];
      final envAthleteJwt = env['SMOKE_ATHLETE_JWT'];
      final envAthleteId = env['SMOKE_ATHLETE_ID'];
      final envOtherJwt = env['SMOKE_OTHER_CLUB_JWT'];

      final isLiveMode =
          envUrl != null &&
          envUrl.isNotEmpty &&
          envKey != null &&
          envKey.isNotEmpty &&
          envAthleteJwt != null &&
          envAthleteJwt.isNotEmpty &&
          envAthleteId != null &&
          envAthleteId.isNotEmpty &&
          envOtherJwt != null &&
          envOtherJwt.isNotEmpty;

      final config = isLiveMode
          ? SupabaseEnvConfig.validated(url: envUrl, publishableKey: envKey)
          : SupabaseEnvConfig.validated(
              url: 'http://127.0.0.1:54321',
              publishableKey: 'sb_publishable_local_smoke',
            );
      final athleteJwt = isLiveMode ? envAthleteJwt : 'jwt-apex-athlete';
      final athleteId = isLiveMode
          ? envAthleteId
          : '01940000-0000-7000-8000-000000009001';
      final otherClubJwt = isLiveMode ? envOtherJwt : 'jwt-other-club';

      final httpTransport = isLiveMode
          ? DartIoSupabaseHttpTransport()
          : _InProcessSupabaseSimulator(
              athleteJwt: athleteJwt,
              athleteId: athleteId,
              otherClubJwt: otherClubJwt,
            );

      final db = AltisLocalDatabase.inMemory();
      addTearDown(db.close);
      final store = DriftOutboxStore(db);
      final logger = GymFloorSetLogger(store);

      // 1. Execute hybrid workout completely offline (Strength + EMOM + Mobility).
      final now = DateTime.now().toUtc();
      final session = WorkoutSession(
        id: UuidV7.generate(now: now),
        clubId: _clubId,
        groupId: _groupId,
        athleteId: athleteId,
        workoutTemplateId: _templateId,
        scheduledFor: '2026-12-26',
        selectedTier: ScalingTier.performance,
        startedAt: now.subtract(const Duration(minutes: 40)),
        completedAt: now,
        status: SessionStatus.completed,
        readinessScore: 4,
        sorenessScore: 2,
        sessionRpe: 8,
        athleteNotes: 'OPS-2 offline hybrid smoke session',
        clientUpdatedAt: now,
      );
      await store.saveSessionAtomic(session);
      await logger.logSet(
        clubId: _clubId,
        sessionId: session.id,
        workoutBlockId: _blockStrengthId,
        blockItemId: _itemStrengthId,
        exerciseId: _exerciseSquatId,
        setIndex: 1,
        result: const StrengthSetResult(reps: 5, load: 112.5, rpe: 8.0),
        now: now.add(const Duration(milliseconds: 10)),
      );
      await logger.logSet(
        clubId: _clubId,
        sessionId: session.id,
        workoutBlockId: _blockEmomId,
        blockItemId: _itemEmomId,
        exerciseId: _exerciseRowId,
        setIndex: 1,
        result: const ConditioningRoundResult(
          elapsedSeconds: 45,
          calories: 15,
          avgWatts: 265,
        ),
        now: now.add(const Duration(milliseconds: 20)),
      );
      await logger.logSet(
        clubId: _clubId,
        sessionId: session.id,
        workoutBlockId: _blockMobilityId,
        blockItemId: _itemMobilityId,
        exerciseId: _exerciseMobilityId,
        setIndex: 1,
        result: const MobilityHoldResult(
          holdSeconds: 60,
          completedBothSides: true,
        ),
        now: now.add(const Duration(milliseconds: 30)),
      );

      final queuedOps = await store.pendingBatch(limit: 50);
      expect(queuedOps.length, 4);

      final syncTransport = SupabaseSyncTransport(
        config: config,
        accessTokenProvider: () => athleteJwt,
        transport: httpTransport,
      );
      final worker = OutboxSyncWorker(store: store, transport: syncTransport);

      // 2. First sync flush commits 1 session + 3 polymorphic set_logs.
      final firstFlush = await worker.flushOnce();
      expect((firstFlush as Ok<int>).value, 4);
      expect(await store.pendingCount(), 0);

      // 3. Re-enqueue identical operations and flush a second time (retry replay).
      for (final op in queuedOps) {
        await store.enqueue(op);
      }
      final secondFlush = await worker.flushOnce();
      expect((secondFlush as Ok<int>).value, 4);
      expect(await store.pendingCount(), 0);

      // 4. Verify exactly 3 set_logs exist (0 duplicates) for the athlete.
      final readUri = Uri.parse(
        '${config.restUri}/set_logs'
        '?select=id,idempotency_key,result_type'
        '&workout_session_id=eq.${session.id}',
      );
      final athleteRead = await httpTransport.send(
        method: 'GET',
        uri: readUri,
        headers: {
          'apikey': config.publishableKey,
          'authorization': 'Bearer $athleteJwt',
          'accept': 'application/json',
        },
      );
      expect(athleteRead.statusCode, 200);
      final athleteRows = (jsonDecode(athleteRead.body) as List<Object?>)
          .cast<Map<String, Object?>>();
      expect(athleteRows.length, 3);
      expect(athleteRows.map((r) => r['result_type']).toSet(), {
        'strength_set',
        'conditioning_round',
        'mobility_hold',
      });

      // 5. Verify isolated cross-club athlete reads 0 rows under RLS.
      final otherRead = await httpTransport.send(
        method: 'GET',
        uri: readUri,
        headers: {
          'apikey': config.publishableKey,
          'authorization': 'Bearer $otherClubJwt',
          'accept': 'application/json',
        },
      );
      expect(otherRead.statusCode, 200);
      final otherRows = jsonDecode(otherRead.body) as List<Object?>;
      expect(otherRows, isEmpty);
    },
  );
}
