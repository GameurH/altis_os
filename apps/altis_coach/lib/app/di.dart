import 'package:altis_analytics/altis_analytics.dart';
import 'package:altis_auth/altis_auth.dart';
import 'package:altis_club/altis_club.dart';
import 'package:get_it/get_it.dart';

final GetIt coachDi = GetIt.instance;

void configureCoachDependencies({
  SupabaseEnvConfig? envConfig,
  AuthSessionRepository? authRepository,
  ClubInviteGateway? inviteGateway,
  ClubRosterRepository? clubRosterRepository,
  ExerciseLibraryRepository? exerciseLibraryRepository,
}) {
  final config = envConfig ?? SupabaseEnvConfig.fromEnvironment();
  if (!coachDi.isRegistered<SupabaseEnvConfig>()) {
    coachDi.registerSingleton<SupabaseEnvConfig>(config);
  }
  if (!coachDi.isRegistered<AuthSessionRepository>()) {
    coachDi.registerLazySingleton<AuthSessionRepository>(
      () => authRepository ?? SupabaseAuthRepository(config: config),
    );
  }
  if (!coachDi.isRegistered<ClubInviteGateway>()) {
    coachDi.registerLazySingleton<ClubInviteGateway>(
      () => inviteGateway ?? SupabaseClubInviteGateway(config: config),
    );
  }
  if (!coachDi.isRegistered<AuthSessionController>()) {
    coachDi.registerLazySingleton<AuthSessionController>(
      () => AuthSessionController(
        repository: coachDi<AuthSessionRepository>(),
        inviteGateway: coachDi<ClubInviteGateway>(),
      ),
    );
  }
  if (!coachDi.isRegistered<ClubRosterRepository>()) {
    coachDi.registerLazySingleton<ClubRosterRepository>(
      () =>
          clubRosterRepository ?? SupabaseClubRosterRepository(config: config),
    );
  }
  if (!coachDi.isRegistered<ExerciseLibraryRepository>()) {
    coachDi.registerLazySingleton<ExerciseLibraryRepository>(
      () =>
          exerciseLibraryRepository ??
          SupabaseExerciseLibraryRepository(config: config),
    );
  }
  if (!coachDi.isRegistered<ClubWorkspaceController>()) {
    coachDi.registerLazySingleton<ClubWorkspaceController>(
      () => ClubWorkspaceController(
        repository: coachDi<ClubRosterRepository>(),
        inviteGateway: coachDi<ClubInviteGateway>(),
        sessionContextProvider: () =>
            switch (coachDi<AuthSessionController>().currentState) {
              AuthAuthenticated(:final context) => context,
              _ => null,
            },
        accessTokenProvider: () =>
            coachDi<AuthSessionRepository>().currentSession()?.accessToken,
      ),
    );
  }
  if (!coachDi.isRegistered<ExerciseLibraryController>()) {
    coachDi.registerLazySingleton<ExerciseLibraryController>(
      () => ExerciseLibraryController(
        repository: coachDi<ExerciseLibraryRepository>(),
        sessionContextProvider: () =>
            switch (coachDi<AuthSessionController>().currentState) {
              AuthAuthenticated(:final context) => context,
              _ => null,
            },
        accessTokenProvider: () =>
            coachDi<AuthSessionRepository>().currentSession()?.accessToken,
      ),
    );
  }
  if (!coachDi.isRegistered<ReadinessTriageEvaluator>()) {
    coachDi.registerLazySingleton<ReadinessTriageEvaluator>(
      ReadinessTriageEvaluator.new,
    );
  }
}
