import 'package:altis_auth/altis_auth.dart';
import 'package:altis_session/altis_session.dart';
import 'package:altis_sync/altis_sync.dart';
import 'package:get_it/get_it.dart';

final GetIt athleteDi = GetIt.instance;

void configureAthleteDependencies({
  SupabaseEnvConfig? envConfig,
  AuthSessionRepository? authRepository,
  ClubInviteGateway? inviteGateway,
  AltisLocalDatabase? localDatabase,
  OutboxStore? outboxStore,
  SyncTransport? syncTransport,
}) {
  final config = envConfig ?? SupabaseEnvConfig.fromEnvironment();
  if (!athleteDi.isRegistered<SupabaseEnvConfig>()) {
    athleteDi.registerSingleton<SupabaseEnvConfig>(config);
  }
  if (!athleteDi.isRegistered<AuthSessionRepository>()) {
    athleteDi.registerLazySingleton<AuthSessionRepository>(
      () => authRepository ?? SupabaseAuthRepository(config: config),
    );
  }
  if (!athleteDi.isRegistered<ClubInviteGateway>()) {
    athleteDi.registerLazySingleton<ClubInviteGateway>(
      () => inviteGateway ?? SupabaseClubInviteGateway(config: config),
    );
  }
  if (!athleteDi.isRegistered<AuthSessionController>()) {
    athleteDi.registerLazySingleton<AuthSessionController>(
      () => AuthSessionController(
        repository: athleteDi<AuthSessionRepository>(),
        inviteGateway: athleteDi<ClubInviteGateway>(),
      ),
    );
  }
  if (!athleteDi.isRegistered<AltisLocalDatabase>()) {
    athleteDi.registerLazySingleton<AltisLocalDatabase>(
      () => localDatabase ?? AltisLocalDatabase.inMemory(),
      dispose: (db) => db.close(),
    );
  }
  if (!athleteDi.isRegistered<OutboxStore>()) {
    athleteDi.registerLazySingleton<OutboxStore>(
      () => outboxStore ?? DriftOutboxStore(athleteDi<AltisLocalDatabase>()),
    );
  }
  if (!athleteDi.isRegistered<SyncTransport>()) {
    athleteDi.registerLazySingleton<SyncTransport>(
      () =>
          syncTransport ??
          SupabaseSyncTransport(
            config: config,
            accessTokenProvider: () => athleteDi<AuthSessionRepository>()
                .currentSession()
                ?.accessToken,
          ),
    );
  }
  if (!athleteDi.isRegistered<OutboxSyncWorker>()) {
    athleteDi.registerLazySingleton<OutboxSyncWorker>(
      () => OutboxSyncWorker(
        store: athleteDi<OutboxStore>(),
        transport: athleteDi<SyncTransport>(),
      ),
    );
  }
  if (!athleteDi.isRegistered<GymFloorSetLogger>()) {
    athleteDi.registerLazySingleton<GymFloorSetLogger>(
      () => GymFloorSetLogger(athleteDi<OutboxStore>()),
    );
  }
}
