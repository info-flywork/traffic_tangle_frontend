import 'package:get_it/get_it.dart';
import 'package:traffic_tangle/core/integrations/integrations.dart';
import 'package:traffic_tangle/core/session/player_session.dart';
import 'package:traffic_tangle/core/utils/constants/string_constants.dart';
import 'package:traffic_tangle/data/repository/progress_remote.dart';

/// Backend bağlantıları (FB-3) — `configureDependencies()` sonunda çağrılır
/// (tools/integrate.py bağlar). Cihaz girişi: Firebase / OneSignal yok.
void registerAppIntegrations(GetIt getIt) {
  Integrations.register(getIt, useMock: StringConstants.useMock);
  getIt
    // Mock modunda (testler, golden, önizleme) ilerleme yalnızca cihazda
    ..registerLazySingleton<ProgressRemote>(
      () => StringConstants.useMock
          ? LocalProgressRemote()
          : ApiProgressRemote(getIt(), getIt()),
    )
    ..registerLazySingleton<PlayerSession>(
      () => PlayerSession(getIt(), getIt(), getIt(), getIt(), getIt()),
    );
}
