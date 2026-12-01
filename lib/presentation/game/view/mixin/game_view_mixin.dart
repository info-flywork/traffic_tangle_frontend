part of '../game_view.dart';

// Süre kontrolcüsü, yaşam döngüsü ve yönlendirme; iş kuralı BLoC'ta.
mixin GameViewMixin
    on
        State<GameView>,
        TickerProviderStateMixin<GameView>,
        WidgetsBindingObserver {
  GameBloc get _bloc => context.read<GameBloc>();

  late final LevelClockController clock = LevelClockController(
    vsync: this,
    onEvents: (events) => _bloc.add(GameClockEvents(events)),
  );
  GameSession? _attached;
  bool _started = false;
  bool _navigated = false;
  GameArgs? _args;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    clock.pause(); // tembel alan dispose'ta ilk kez kurulmasın (hata ekranı)
  }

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
    final current = _bloc.state;
    if (current is GameReady) {
      _syncClock(current); // zaten yüklü state (ör. yeniden kurulum)
    } else {
      _args = extra is GameArgs ? extra : null;
      _bloc.add(GameStarted(_args));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    clock.dispose();
    AppSnackbar.clear();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final foreground = state == AppLifecycleState.resumed;
    _bloc.feedback.sound.onLifecycleChanged(foreground: foreground);
    if (foreground) {
      final current = _bloc.state;
      if (current is GameReady) _syncClock(current);
    } else {
      clock.pause();
      if (state != AppLifecycleState.inactive) {
        _bloc.add(const GameAppBackgrounded());
      }
    }
  }

  void onStateChanged(BuildContext context, GameState state) {
    if (state is GameError) {
      AppSnackbar.show(
        context: context,
        text: LocaleKeys.common_unexpected_error.tr(),
        type: SnackBarType.failure,
      );
    }
    if (state is! GameReady) return;
    _syncClock(state);
    if (_navigated) return;
    if (state.exit != null) _navigated = true;
    switch (state.exit) {
      case GameExit.city:
        context.go(RoutePaths.sectionSelect.path);
      case GameExit.levelComplete:
        // Son aracın tünele girişi ve çıkış efekti bitsin, sonra sonuç.
        // Sonuç kaydı sürerken animasyon başlamış olabilir: kalan süre +
        // kısa bir nefes (araç tamamen gözden kaybolsun).
        final left = _ExitFxLayer.busyUntil.difference(DateTime.now());
        final wait =
            (left.isNegative ? Duration.zero : left) +
            GameConfig.levelCompleteDelay;
        Future<void>.delayed(wait, () {
          if (!mounted) return;
          context.go(RoutePaths.levelComplete.path, extra: state.result);
        });
      case GameExit.sectionSelect:
        context.go(RoutePaths.sectionSelect.path);
      case null:
    }
  }

  /// Oturum değiştiyse bağlar; yalnızca "playing" aşamasında süre akar.
  void _syncClock(GameReady state) {
    if (!identical(_attached, state.session)) {
      _attached = state.session;
      clock.attach(state.session);
    } else {
      clock.sync();
    }
    if (state.phase == GamePhase.playing && state.snapshot.isPlaying) {
      clock.start();
    } else {
      clock.pause();
    }
  }

  void onRetry() {
    _navigated = false;
    _bloc.add(GameStarted(_args));
  }

  void onBack() {
    if (!_bloc.isClosed) _bloc.add(const GameBackTapped());
  }

  void onSettings() => context.push(RoutePaths.settings.path);
}
