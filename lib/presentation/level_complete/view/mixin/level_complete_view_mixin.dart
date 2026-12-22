part of '../level_complete_view.dart';

mixin LevelCompleteViewMixin on State<LevelCompleteView> {
  LevelCompleteBloc get _bloc => context.read<LevelCompleteBloc>();

  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    Object? extra;
    try {
      extra = GoRouterState.of(context).extra;
    } on Object {
      extra = null; // router dışında (test)
    }
    if (_bloc.state is! LevelCompleteInitial) return;
    if (extra is LevelResult) {
      _bloc.add(LevelCompleteStarted(extra));
    } else {
      // extra yok (deep link) → şehre
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.go(RoutePaths.sectionSelect.path);
      });
    }
  }

  void onStateChanged(BuildContext context, LevelCompleteState state) {
    if (state is LevelCompleteReady && state.exit != null) {
      unawaited(_leave(state, state.exit!));
    }
  }

  Future<void> _leave(LevelCompleteReady state, LevelCompleteExit exit) async {
    // Geçiş reklamı: sıklık kuralı uygunsa gösterilir, kapanınca devam
    if (AppAds.supported) {
      await AppAds.instance.onLevelFinished(
        levelNumber: state.result.levelNumber,
      );
      if (!mounted) return;
    }
    switch (exit) {
      case LevelCompleteExit.nextLevel:
        await LivesGate.play(
          context,
          () => context.go(
            RoutePaths.game.path,
            extra: GameArgs.play(state.result.levelNumber + 1),
          ),
        );
      case LevelCompleteExit.replayLevels:
        context.go(RoutePaths.sectionSelect.path);
    }
  }
}
