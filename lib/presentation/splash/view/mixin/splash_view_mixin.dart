part of '../splash_view.dart';

mixin SplashViewMixin on State<SplashView> {
  void onStateChanged(BuildContext context, SplashState state) {
    if (state is! SplashReady) return;
    final args = state.gameArgs;
    if (args != null) {
      context.go(RoutePaths.game.path, extra: args);
    } else {
      context.go(RoutePaths.sectionSelect.path);
    }
  }
}
