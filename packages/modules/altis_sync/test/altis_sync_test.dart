import 'dart:convert';
import 'dart:io';

import 'package:altis_auth/altis_auth.dart';
import 'package:altis_core/altis_core.dart';
import 'package:altis_sync/altis_sync.dart';
import 'package:test/test.dart';

final class _FakeHttpTransport implements SupabaseHttpTransport {
  _FakeHttpTransport(this._handler);

  final Future<HttpResponseData> Function({
    required String method,
    required Uri uri,
    required Map<String, String> headers,
    String? body,
  })
  _handler;

  final List<({String method, Uri uri, String? body})> requests = [];

  @override
  Future<HttpResponseData> send({
    required String method,
    required Uri uri,
    required Map<String, String> headers,
    String? body,
  }) {
    requests.add((method: method, uri: uri, body: body));
    return _handler(method: method, uri: uri, headers: headers, body: body);
  }
}

final class _StormTransport implements SyncTransport {
  int calls = 0;
  final Map<String, int> serverCommitCounts = <String, int>{};

  @override
  Future<Result<Set<String>>> pushBatch(List<OutboxOperation> batch) async {
    calls += 1;
    // Simulate 3 consecutive flaky retry storms before accepting the payload.
    if (calls <= 3) {
      return const Err<Set<String>>(
        SyncFailure('Cellular dead-zone timeout', isRetryable: true),
      );
    }
    for (final op in batch) {
      // Postgres ON CONFLICT (idempotency_key) keeps exactly one row.
      serverCommitCounts.putIfAbsent(op.idempotencyKey, () => 1);
    }
    return Ok<Set<String>>(batch.map((e) => e.idempotencyKey).toSet());
  }
}

final class _SelectivePoisonTransport implements SyncTransport {
  _SelectivePoisonTransport(this.poisonKey, {this.failAuth = false});

  final String poisonKey;
  final bool failAuth;
  final Set<String> acceptedKeys = <String>{};

  @override
  Future<Result<Set<String>>> pushBatch(List<OutboxOperation> batch) async {
    if (failAuth) {
      return const Err<Set<String>>(
        AuthorizationFailure('JWT expired', code: 'HTTP_401'),
      );
    }
    if (batch.any((op) => op.idempotencyKey == poisonKey)) {
      return const Err<Set<String>>(
        ValidationFailure('Invalid metrics schema_v', code: 'HTTP_422'),
      );
    }
    final keys = batch.map((e) => e.idempotencyKey).toSet();
    acceptedKeys.addAll(keys);
    return Ok<Set<String>>(keys);
  }
}

SetLog _sampleSetLog({
  required String sessionId,
  required int setIndex,
  required DateTime at,
  String? idempotencyKey,
}) => SetLog(
  id: UuidV7.generate(now: at),
  clubId: 'club-1',
  workoutSessionId: sessionId,
  blockItemId: 'item-1',
  exerciseId: 'ex-squat',
  setIndex: setIndex,
  result: StrengthSetResult(reps: 5, load: 100.0 + setIndex * 2.5, rpe: 8.0),
  idempotencyKey: idempotencyKey ?? '$sessionId:item-1:$setIndex',
  completedAt: at,
  clientUpdatedAt: at,
);

void main() {
  test(
    'DriftOutboxStore persists across SQLite restart with 0 lost sets',
    () async {
      final tempDir = await Directory.systemTemp.createTemp('altis_sync_test_');
      final dbFile = File('${tempDir.path}/altis.sqlite');
      addTearDown(() async {
        if (tempDir.existsSync()) {
          await tempDir.delete(recursive: true);
        }
      });

      final t0 = DateTime.utc(2026, 12, 26, 12, 0);
      final db1 = AltisLocalDatabase.file(dbFile);
      final store1 = DriftOutboxStore(db1);

      final session = WorkoutSession(
        id: UuidV7.generate(now: t0),
        clubId: 'club-1',
        groupId: 'group-1',
        athleteId: 'ath-1',
        scheduledFor: '2026-12-26',
        startedAt: t0,
        completedAt: t0.add(const Duration(minutes: 45)),
        status: SessionStatus.completed,
        clientUpdatedAt: t0.add(const Duration(minutes: 45)),
      );
      await store1.saveSessionAtomic(session);
      await store1.saveSetLogAtomic(
        _sampleSetLog(sessionId: session.id, setIndex: 1, at: t0),
      );
      // Stale in_progress update must NOT regress completed status.
      await db1.upsertWorkoutSession(
        WorkoutSession(
          id: session.id,
          clubId: 'club-1',
          groupId: 'group-1',
          athleteId: 'ath-1',
          scheduledFor: '2026-12-26',
          startedAt: t0,
          status: SessionStatus.inProgress,
          clientUpdatedAt: t0.add(const Duration(minutes: 50)),
        ),
      );
      await db1.close();

      // Simulate app restart against same SQLite file.
      final db2 = AltisLocalDatabase.file(dbFile);
      addTearDown(db2.close);
      final store2 = DriftOutboxStore(db2);

      final loadedSession = await db2.getWorkoutSession(session.id);
      expect(loadedSession?.status, SessionStatus.completed);
      expect(loadedSession?.completedAt, t0.add(const Duration(minutes: 45)));

      final loadedSets = await db2.getSetLogsForSession(session.id);
      expect(loadedSets.length, 1);
      expect(await store2.pendingCount(), 2);
    },
  );

  test(
    'OutboxSyncWorker survives 3 retry storms with backoff, 0 lost sets, and 0 duplicates',
    () async {
      final db = AltisLocalDatabase.inMemory();
      addTearDown(db.close);
      final store = DriftOutboxStore(db);
      final transport = _StormTransport();
      var now = DateTime.utc(2026, 12, 26, 12, 0, 0);
      final worker = OutboxSyncWorker(
        store: store,
        transport: transport,
        clock: () => now,
      );

      final setLog = _sampleSetLog(
        sessionId: 'session-1',
        setIndex: 1,
        at: now,
      );
      // Duplicate tap / replay with identical idempotency key.
      await store.saveSetLogAtomic(setLog);
      await store.saveSetLogAtomic(setLog);
      expect(await store.pendingCount(), 1);

      // Storm 1 fails (backoff 2s).
      expect(await worker.flushOnce(), isA<Err<int>>());
      expect(await store.pendingBatch(now: now), isEmpty);
      now = now.add(const Duration(seconds: 2));

      // Storm 2 fails (backoff 4s).
      expect(await worker.flushOnce(), isA<Err<int>>());
      expect(await store.pendingBatch(now: now), isEmpty);
      now = now.add(const Duration(seconds: 4));

      // Storm 3 fails (backoff 8s).
      expect(await worker.flushOnce(), isA<Err<int>>());
      expect(await store.pendingBatch(now: now), isEmpty);
      now = now.add(const Duration(seconds: 8));

      // Reconnect succeeds and commits exactly once.
      final res = await worker.flushOnce();
      expect((res as Ok<int>).value, 1);
      expect(await store.pendingCount(), 0);
      expect(transport.serverCommitCounts, {'session-1:item-1:1': 1});
    },
  );

  test(
    'Permanent 4xx quarantines into sync_dead_letter without stalling valid ops; 401 never quarantines',
    () async {
      final db = AltisLocalDatabase.inMemory();
      addTearDown(db.close);
      final store = DriftOutboxStore(db);
      final t0 = DateTime.utc(2026, 12, 26, 12, 0);

      await store.saveSetLogAtomic(
        _sampleSetLog(sessionId: 's1', setIndex: 1, at: t0),
      );
      await store.saveSetLogAtomic(
        _sampleSetLog(
          sessionId: 's1',
          setIndex: 2,
          at: t0.add(const Duration(seconds: 1)),
        ),
      );
      await store.saveSetLogAtomic(
        _sampleSetLog(
          sessionId: 's1',
          setIndex: 3,
          at: t0.add(const Duration(seconds: 2)),
        ),
      );

      // 401 auth expiration must back off WITHOUT moving sets to dead letter.
      final authWorker = OutboxSyncWorker(
        store: store,
        transport: _SelectivePoisonTransport('s1:item-1:2', failAuth: true),
        clock: () => t0,
      );
      expect(await authWorker.flushOnce(), isA<Err<int>>());
      expect(await store.deadLetters(), isEmpty);
      expect(await store.pendingCount(), 3);

      // After token refresh + clock advance, permanent 422 isolates ONLY set 2.
      final poisonTransport = _SelectivePoisonTransport('s1:item-1:2');
      final worker = OutboxSyncWorker(
        store: store,
        transport: poisonTransport,
        clock: () => t0.add(const Duration(seconds: 10)),
      );
      final res = await worker.flushOnce();
      expect((res as Ok<int>).value, 2);
      expect(poisonTransport.acceptedKeys, {'s1:item-1:1', 's1:item-1:3'});
      expect(await store.pendingCount(), 0);

      final dead = await store.deadLetters();
      expect(dead.length, 1);
      expect(dead.single.operation.idempotencyKey, 's1:item-1:2');
      expect(dead.single.errorCode, 'HTTP_422');
    },
  );

  test(
    'OutboxSyncWorker enforces 50-op batch cap and drains 65 operations cleanly',
    () async {
      final store = InMemoryOutboxStore();
      final batchSizes = <int>[];
      final transport = _CapturingTransport(batchSizes);
      final worker = OutboxSyncWorker(
        store: store,
        transport: transport,
        maxBatchSize: 100, // Clamped internally to 50.
      );
      expect(worker.maxBatchSize, 50);

      final base = DateTime.utc(2026, 12, 26, 12, 0);
      for (var i = 1; i <= 65; i++) {
        await store.enqueue(
          OutboxOperation(
            id: UuidV7.generate(now: base.add(Duration(milliseconds: i))),
            clubId: 'club-1',
            entityType: OutboxEntityType.setLog,
            entityId: 'set-$i',
            idempotencyKey: 's1:item-1:$i',
            payload: {'set_index': i},
            clientUpdatedAt: base.add(Duration(milliseconds: i)),
          ),
        );
      }

      final drained = await worker.drainAll();
      expect((drained as Ok<int>).value, 65);
      expect(batchSizes, [50, 15]);
      expect(await store.pendingCount(), 0);
    },
  );

  test(
    'SupabaseSyncTransport & WatermarkDeltaPuller match PostgREST wire contracts',
    () async {
      final db = AltisLocalDatabase.inMemory();
      addTearDown(db.close);
      final config = SupabaseEnvConfig.validated(
        url: 'http://127.0.0.1:54321',
        publishableKey: 'sb_publishable_local_dev',
      );
      final fakeHttp = _FakeHttpTransport(({
        required method,
        required uri,
        required headers,
        body,
      }) async {
        if (uri.path.endsWith('/rpc/sync_push_batch')) {
          final decoded = jsonDecode(body!) as Map<String, Object?>;
          final ops = decoded['p_operations']! as List<Object?>;
          final keys = ops
              .cast<Map<String, Object?>>()
              .map((o) => o['idempotency_key'])
              .toList();
          return HttpResponseData(
            statusCode: 200,
            body: jsonEncode({'acked_keys': keys}),
          );
        }
        if (uri.path.endsWith('/workout_templates')) {
          return HttpResponseData(
            statusCode: 200,
            body: jsonEncode([
              {
                'id': 'wt-1',
                'club_id': 'club-1',
                'program_week_id': 'pw-1',
                'title': 'Lower Strength + EMOM',
                'updated_at': '2026-12-26T12:10:00Z',
              },
            ]),
          );
        }
        if (uri.path.endsWith('/exercises')) {
          return HttpResponseData(
            statusCode: 200,
            body: jsonEncode([
              {
                'id': 'ex-1',
                'club_id': null,
                'name': 'Back Squat',
                'movement_pattern': 'knee_dominant',
                'updated_at': '2026-12-26T12:12:00Z',
              },
            ]),
          );
        }
        if (uri.path.endsWith('/athlete_benchmarks')) {
          return HttpResponseData(
            statusCode: 200,
            body: jsonEncode([
              {
                'id': 'bm-1',
                'club_id': 'club-1',
                'athlete_id': 'ath-1',
                'exercise_id': 'ex-1',
                'metric_key': '1rm_kg',
                'value': '140.000',
                'unit': 'kg',
                'measured_at': '2026-12-26T12:15:00Z',
              },
            ]),
          );
        }
        return const HttpResponseData(statusCode: 404, body: '{}');
      });

      final syncTransport = SupabaseSyncTransport(
        config: config,
        accessTokenProvider: () => 'jwt-ath',
        transport: fakeHttp,
      );
      final pushRes = await syncTransport.pushBatch([
        OutboxOperation(
          id: UuidV7.generate(),
          clubId: 'club-1',
          entityType: OutboxEntityType.athleteBenchmark,
          entityId: 'bm-1',
          idempotencyKey: 'benchmark:bm-1',
          payload: const {'id': 'bm-1', 'value': 140},
          clientUpdatedAt: DateTime.utc(2026, 12, 26, 12, 15),
        ),
      ]);
      expect((pushRes as Ok<Set<String>>).value, {'benchmark:bm-1'});

      final puller = WatermarkDeltaPuller(
        database: db,
        config: config,
        accessTokenProvider: () => 'jwt-ath',
        transport: fakeHttp,
      );
      final pulled = await puller.pullClubDeltas(
        clubId: 'club-1',
        athleteId: 'ath-1',
      );
      expect((pulled as Ok<int>).value, 3);
      expect((await db.getCachedWorkouts('club-1')).single['id'], 'wt-1');
      expect(
        (await db.getCachedExercises(clubId: 'club-1')).single['name'],
        'Back Squat',
      );
      expect(
        (await db.getBenchmarks(athleteId: 'ath-1')).single.value,
        closeTo(140.0, 0.001),
      );
      expect(
        await db.getWatermark('workout_templates', 'club-1'),
        DateTime.utc(2026, 12, 26, 12, 10),
      );

      // Second pull includes watermark filter query param (`updated_at=gt...`).
      await puller.pullClubDeltas(clubId: 'club-1', athleteId: 'ath-1');
      final secondWorkoutReq = fakeHttp.requests
          .where((r) => r.uri.path.endsWith('/workout_templates'))
          .last;
      expect(
        secondWorkoutReq.uri.queryParameters['updated_at'],
        startsWith('gt.'),
      );
    },
  );

  test(
    'WatermarkDeltaPuller hydrates nested blocks, items, scaling variants & category offline',
    () async {
      final db = AltisLocalDatabase.inMemory();
      addTearDown(db.close);
      final config = SupabaseEnvConfig.validated(
        url: 'http://127.0.0.1:54321',
        publishableKey: 'sb_publishable_local_dev',
      );
      var callVersion = 1;
      final fakeHttp = _FakeHttpTransport(({
        required method,
        required uri,
        required headers,
        body,
      }) async {
        if (uri.path.endsWith('/workout_templates')) {
          expect(
            uri.queryParameters['select'],
            WatermarkDeltaPuller.hydratedWorkoutSelect,
          );
          final updatedAt = callVersion == 1
              ? '2026-12-26T12:00:00Z'
              : '2026-12-26T12:30:00Z';
          return HttpResponseData(
            statusCode: 200,
            body: jsonEncode([
              {
                'id': '01940000-0000-7000-8000-000000002201',
                'club_id': 'club-1',
                'program_week_id': 'pw-1',
                'day_of_week': 1,
                'title': 'Hybrid Mobility Session v$callVersion',
                'estimated_minutes': 50,
                'coach_brief': 'Move smoothly',
                'version': callVersion,
                'updated_at': updatedAt,
                'program_weeks': {
                  'id': 'pw-1',
                  'program_id': 'prog-1',
                  'week_number': 1,
                  'phase_label': 'Base',
                  'deload_factor': 1.0,
                  'programs': {
                    'id': 'prog-1',
                    'category': 'mobility_recovery',
                    'title': 'Recovery Track',
                    'status': 'published',
                    'requires_non_medical_ack': true,
                    'version': callVersion,
                  },
                },
                'workout_blocks': [
                  {
                    'id': 'blk-1',
                    'club_id': 'club-1',
                    'workout_template_id':
                        '01940000-0000-7000-8000-000000002201',
                    'position': 0,
                    'block_type': 'mobility_flow',
                    'title': 'Hip Flow',
                    'scaling_overrides': <String, Object?>{},
                    'notes': '',
                    'block_items': [
                      {
                        'id': 'item-1',
                        'club_id': 'club-1',
                        'workout_block_id': 'blk-1',
                        'exercise_id': 'ex-mob',
                        'position': 0,
                        'prescription_type': 'hold_breath',
                        'prescription': {
                          'schema_v': 1,
                          'sets': 2,
                          'hold_sec': 60,
                          'unilateral': true,
                          'breath_cadence': '4-2-6',
                        },
                        'scaling_variants': {
                          'foundations': {'schema_v': 1, 'hold_sec': 45},
                        },
                      },
                    ],
                  },
                ],
              },
            ]),
          );
        }
        return const HttpResponseData(statusCode: 200, body: '[]');
      });

      final puller = WatermarkDeltaPuller(
        database: db,
        config: config,
        accessTokenProvider: () => 'jwt-ath',
        transport: fakeHttp,
      );

      final first = await puller.pullClubDeltas(
        clubId: 'club-1',
        athleteId: 'ath-1',
      );
      expect((first as Ok<int>).value, 1);

      final cachedV1 = await db.getCachedWorkoutTemplates('club-1');
      expect(cachedV1, hasLength(1));
      expect(cachedV1.single.category, ProgramCategory.mobilityRecovery);
      expect(cachedV1.single.requiresNonMedicalBoundary, isTrue);
      expect(cachedV1.single.blocks.single.items, hasLength(1));
      expect(
        cachedV1.single.blocks.single.items.single.scalingVariants,
        contains(ScalingTier.foundations),
      );
      expect(
        await db.getWatermark('workout_templates', 'club-1'),
        DateTime.utc(2026, 12, 26, 12, 0),
      );

      // Re-pull after server publish bumps version & updated_at.
      callVersion = 2;
      final second = await puller.pullClubDeltas(
        clubId: 'club-1',
        athleteId: 'ath-1',
      );
      expect((second as Ok<int>).value, 1);
      final cachedV2 = await db.getCachedWorkoutTemplates('club-1');
      expect(cachedV2.single.version, 2);
      expect(cachedV2.single.title, 'Hybrid Mobility Session v2');
      expect(
        await db.getWatermark('workout_templates', 'club-1'),
        DateTime.utc(2026, 12, 26, 12, 30),
      );
    },
  );
}

final class _CapturingTransport implements SyncTransport {
  _CapturingTransport(this.batchSizes);

  final List<int> batchSizes;

  @override
  Future<Result<Set<String>>> pushBatch(List<OutboxOperation> batch) async {
    batchSizes.add(batch.length);
    return Ok<Set<String>>(batch.map((e) => e.idempotencyKey).toSet());
  }
}
