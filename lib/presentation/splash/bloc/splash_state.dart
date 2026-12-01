import 'package:equatable/equatable.dart';
import 'package:traffic_tangle/presentation/game/game_args.dart';

sealed class SplashState extends Equatable {
  const SplashState();

  @override
  List<Object?> get props => [];
}

final class SplashInitial extends SplashState {
  const SplashInitial();
}

/// Daktilo animasyonu sürüyor; kayıt ve ayarlar arka planda yükleniyor.
final class SplashAnimating extends SplashState {
  const SplashAnimating();
}

/// Animasyon ve yükleme bitti; [gameArgs] null ise şehre gidilir.
final class SplashReady extends SplashState {
  const SplashReady({this.gameArgs});

  final GameArgs? gameArgs;

  @override
  List<Object?> get props => [gameArgs];
}
