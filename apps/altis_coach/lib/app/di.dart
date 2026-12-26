import 'package:altis_analytics/altis_analytics.dart';
import 'package:get_it/get_it.dart';

final GetIt coachDi = GetIt.instance;

void configureCoachDependencies() {
  if (!coachDi.isRegistered<ReadinessTriageEvaluator>()) {
    coachDi.registerLazySingleton<ReadinessTriageEvaluator>(
      ReadinessTriageEvaluator.new,
    );
  }
}
