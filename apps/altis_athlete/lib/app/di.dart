import 'package:altis_session/altis_session.dart';
import 'package:altis_sync/altis_sync.dart';
import 'package:get_it/get_it.dart';

final GetIt athleteDi = GetIt.instance;

void configureAthleteDependencies() {
  if (!athleteDi.isRegistered<OutboxStore>()) {
    athleteDi.registerLazySingleton<OutboxStore>(InMemoryOutboxStore.new);
  }
  if (!athleteDi.isRegistered<GymFloorSetLogger>()) {
    athleteDi.registerLazySingleton<GymFloorSetLogger>(
      () => GymFloorSetLogger(athleteDi<OutboxStore>()),
    );
  }
}
