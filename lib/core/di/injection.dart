import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:traffic_tangle/core/ads/no_ads_store.dart';
import 'package:traffic_tangle/core/cache/query_cache.dart';
import 'package:traffic_tangle/core/di/app_integrations.dart';
import 'package:traffic_tangle/core/game/game_feedback.dart';
import 'package:traffic_tangle/core/haptics/haptic_manager.dart';
import 'package:traffic_tangle/core/managers/auth_cache_manager.dart';
import 'package:traffic_tangle/core/managers/shared_pref_manager.dart';
import 'package:traffic_tangle/core/network/dio_client.dart';
import 'package:traffic_tangle/core/network/network_manager.dart';
import 'package:traffic_tangle/core/network/network_status.dart';
import 'package:traffic_tangle/core/sound/sound_manager.dart';
import 'package:traffic_tangle/core/store/app_database.dart';
import 'package:traffic_tangle/core/store/entity_store.dart';
import 'package:traffic_tangle/core/store/mutation_queue.dart';
import 'package:traffic_tangle/core/store/sync_service.dart';
import 'package:traffic_tangle/core/store/user_data_store.dart';
import 'package:traffic_tangle/data/repository/level_repository.dart';
import 'package:traffic_tangle/data/repository/progress_repository.dart';
import 'package:traffic_tangle/data/repository/settings_repository.dart';
import 'package:traffic_tangle/domain/media/media_repository.dart';
import 'package:traffic_tangle/domain/task/task_repository.dart';
import 'package:traffic_tangle/presentation/game/bloc/game_bloc.dart';
import 'package:traffic_tangle/presentation/level_complete/bloc/level_complete_bloc.dart';
import 'package:traffic_tangle/presentation/section_select/bloc/section_select_bloc.dart';
import 'package:traffic_tangle/presentation/settings/bloc/settings_bloc.dart';
import 'package:traffic_tangle/presentation/splash/bloc/splash_bloc.dart';
import 'package:traffic_tangle/presentation/store/bloc/store_bloc.dart';

final GetIt getIt = GetIt.instance;

/// Üretildi: tools/integrate.py — elle düzenleme yerine manifest'i güncelle.
/// Manager / Network / Repository / global BLoC -> registerLazySingleton
/// Ekran BLoC'ları -> registerFactory
void configureDependencies() {
  getIt
    ..registerLazySingleton<AuthCacheManager>(
      () => AuthCacheManager(const FlutterSecureStorage()),
    )
    ..registerLazySingleton<SharedPrefManager>(() => SharedPrefManager.instance)
    ..registerLazySingleton<NetworkStatus>(
      () => NetworkStatus.instance..start(),
    )
    ..registerLazySingleton<Dio>(
      () => DioClient.create(authCacheManager: getIt(), networkStatus: getIt()),
    )
    ..registerLazySingleton<NetworkManager>(() => NetworkManager(getIt()))
    ..registerLazySingleton<AppDatabase>(AppDatabase.new)
    ..registerLazySingleton<EntityStore>(
      () => SyncService.attach(
        UserDataStore.attach(EntityStore(getIt())),
        getIt(),
      ),
    )
    ..registerLazySingleton<MutationQueue>(
      () => MutationQueue(getIt(), getIt(), getIt(), getIt()),
    )
    ..registerLazySingleton<QueryCache>(() => QueryCache.instance)
    ..registerLazySingleton<MediaRepository>(() => MediaRepository(getIt()))
    ..registerLazySingleton<TaskRepository>(() => TaskRepository(getIt()))
    ..registerLazySingleton<SoundManager>(SoundManager.new)
    ..registerLazySingleton<HapticManager>(HapticManager.new)
    ..registerLazySingleton<LevelRepository>(LevelRepository.new)
    ..registerLazySingleton<ProgressRepository>(
      () => ProgressRepository(getIt(), getIt(), getIt()),
    )
    ..registerLazySingleton<SettingsRepository>(
      () => SettingsRepository(getIt()),
    )
    ..registerLazySingleton<GameFeedback>(() => GameFeedback(getIt(), getIt()))
    ..registerFactory<GameBloc>(() => GameBloc(getIt(), getIt(), getIt()))
    ..registerFactory<LevelCompleteBloc>(
      () => LevelCompleteBloc(getIt(), sound: getIt()),
    )
    ..registerFactory<SectionSelectBloc>(
      () => SectionSelectBloc(getIt(), getIt()),
    )
    ..registerLazySingleton<NoAdsStore>(
      () => NoAdsStore(getIt<SharedPrefManager>().prefs),
    )
    ..registerFactory<SettingsBloc>(
      () => SettingsBloc(getIt(), purchases: getIt(), noAds: getIt()),
    )
    ..registerFactory<StoreBloc>(
      () => StoreBloc(getIt(), getIt(), noAds: getIt()),
    )
    ..registerFactory<SplashBloc>(
      () => SplashBloc(getIt(), getIt(), getIt(), getIt()),
    );
  // Backend entegrasyonları (giriş, premium, push)
  registerAppIntegrations(getIt);
}
