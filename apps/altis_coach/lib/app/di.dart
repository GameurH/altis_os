import 'package:altis_analytics/altis_analytics.dart';
import 'package:altis_auth/altis_auth.dart';
import 'package:get_it/get_it.dart';

final GetIt coachDi = GetIt.instance;

void configureCoachDependencies({
  SupabaseEnvConfig? envConfig,
  AuthSessionRepository? authRepository,
  ClubInviteGateway? inviteGateway,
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
  if (!coachDi.isRegistered<ReadinessTriageEvaluator>()) {
    coachDi.registerLazySingleton<ReadinessTriageEvaluator>(
      ReadinessTriageEvaluator.new,
    );
  }
}
