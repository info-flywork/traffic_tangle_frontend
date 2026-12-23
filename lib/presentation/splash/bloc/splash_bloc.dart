import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:traffic_tangle/core/di/injection.dart';
import 'package:traffic_tangle/core/haptics/haptic_manager.dart';
import 'package:traffic_tangle/core/session/player_session.dart';
import 'package:traffic_tangle/core/sound/sound_manager.dart';
import 'package:traffic_tangle/data/repository/progress_repository.dart';
import 'package:traffic_tangle/data/repository/settings_repository.dart';
import 'package:traffic_tangle/presentation/game/game_args.dart';
import 'package:traffic_tangle/presentation/splash/bloc/splash_event.dart';
import 'package:traffic_tangle/presentation/splash/bloc/splash_state.dart';

class SplashBloc extends Bloc<SplashEvent, SplashState> {
  SplashBloc(this._progress, this._settings, this._sound, this._player)
    : super(const SplashInitial()) {
    on<SplashStarted>(_onStarted);
    on<SplashAnimationFinished>(_onAnimationFinished);
  }

  final ProgressRepository _progress;
  final SettingsRepository _settings;
  final SoundManager _sound;
  final PlayerSession _player;

  GameArgs? _destination;
  bool _loaded = false;
  bool _animationDone = false;

  Future<void> _onStarted(
    SplashStarted event,
    Emitter<SplashState> emit,
  ) async {
    _loaded = false;
    _animationDone = false;
    // Ses / titreşim ayarlara bağlanır, efektler ve müzik yüklenir; müzik
    // ayar açıksa çalar.
    _sound.bindSettings(_settings.watchSettings());
    if (getIt.isRegistered<HapticManager>()) {
      getIt<HapticManager>().bindSettings(_settings.watchSettings());
    }
    unawaited(_sound.preload());
    _sound.startMusic();
    emit(const SplashAnimating());
    // Cihaz oturumu + sunucu eşitlemesi arkada: splash ağı beklemez, ağ yoksa
    // oyun yerel kayıtla açılır (yerel-önce).
    unawaited(_player.start());
    // AR-38: bağımsız okumalar paralel; ek bekleme yok (AR-36).
    try {
      final (progress, saved, _) = await (
        _progress.watchProgress().first,
        _progress.getSavedGame(),
        _settings.watchSettings().first,
      ).wait;
      _destination = !progress.tutorialSeen
          ? const GameArgs.tutorial()
          // Eski sürümden kalan, geçilmiş bir bölümün kaydı açılmaz.
          : (saved != null && saved.levelNumber >= progress.highestUnlockedLevel
                ? GameArgs.resume(saved)
                : null);
    } on Object {
      // Kayıt okunamadı: takılma, şehre git (ilerleme varsayılanlarla açılır).
      _destination = null;
    }
    _loaded = true;
    _emitReadyIfDone(emit);
  }

  Future<void> _onAnimationFinished(
    SplashAnimationFinished event,
    Emitter<SplashState> emit,
  ) async {
    _animationDone = true;
    _emitReadyIfDone(emit);
  }

  void _emitReadyIfDone(Emitter<SplashState> emit) {
    if (_loaded && _animationDone) {
      emit(SplashReady(gameArgs: _destination));
    }
  }
}
