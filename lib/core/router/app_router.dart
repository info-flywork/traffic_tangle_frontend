import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:traffic_tangle/core/di/injection.dart';
import 'package:traffic_tangle/core/router/route_paths.dart';
import 'package:traffic_tangle/presentation/game/bloc/game_bloc.dart';
import 'package:traffic_tangle/presentation/game/view/game_view.dart';
import 'package:traffic_tangle/presentation/level_complete/bloc/level_complete_bloc.dart';
import 'package:traffic_tangle/presentation/level_complete/view/level_complete_view.dart';
import 'package:traffic_tangle/presentation/section_select/bloc/section_select_bloc.dart';
import 'package:traffic_tangle/presentation/section_select/bloc/section_select_event.dart';
import 'package:traffic_tangle/presentation/section_select/view/section_select_view.dart';
import 'package:traffic_tangle/presentation/settings/bloc/settings_bloc.dart';
import 'package:traffic_tangle/presentation/settings/bloc/settings_event.dart';
import 'package:traffic_tangle/presentation/settings/view/settings_view.dart';
import 'package:traffic_tangle/presentation/splash/bloc/splash_bloc.dart';
import 'package:traffic_tangle/presentation/splash/bloc/splash_event.dart';
import 'package:traffic_tangle/presentation/splash/view/splash_view.dart';
import 'package:traffic_tangle/presentation/store/bloc/store_bloc.dart';
import 'package:traffic_tangle/presentation/store/bloc/store_event.dart';
import 'package:traffic_tangle/presentation/store/view/store_view.dart';

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

/// Üretildi: tools/integrate.py — elle düzenleme yerine manifest'i güncelle.
final GoRouter appRouter = GoRouter(
  navigatorKey: rootNavigatorKey,
  initialLocation: RoutePaths.splash.path,
  routes: [
    GoRoute(
      path: RoutePaths.game.path,
      name: RoutePaths.game.name,
      builder: (context, state) => BlocProvider(
        create: (_) => getIt<GameBloc>(),
        child: const GameView(),
      ),
    ),
    GoRoute(
      path: RoutePaths.levelComplete.path,
      name: RoutePaths.levelComplete.name,
      builder: (context, state) => BlocProvider(
        create: (_) => getIt<LevelCompleteBloc>(),
        child: const LevelCompleteView(),
      ),
    ),
    GoRoute(
      path: RoutePaths.sectionSelect.path,
      name: RoutePaths.sectionSelect.name,
      builder: (context, state) => BlocProvider(
        create: (_) =>
            getIt<SectionSelectBloc>()..add(const SectionSelectStarted()),
        child: const SectionSelectView(),
      ),
    ),
    GoRoute(
      path: RoutePaths.settings.path,
      name: RoutePaths.settings.name,
      builder: (context, state) => BlocProvider(
        create: (_) => getIt<SettingsBloc>()..add(const SettingsStarted()),
        child: const SettingsView(),
      ),
    ),
    GoRoute(
      path: RoutePaths.store.path,
      name: RoutePaths.store.name,
      builder: (context, state) => BlocProvider(
        create: (_) => getIt<StoreBloc>()..add(const StoreStarted()),
        child: const StoreView(),
      ),
    ),
    GoRoute(
      path: RoutePaths.splash.path,
      name: RoutePaths.splash.name,
      builder: (context, state) => BlocProvider(
        create: (_) => getIt<SplashBloc>()..add(const SplashStarted()),
        child: const SplashView(),
      ),
    ),
  ],
);
