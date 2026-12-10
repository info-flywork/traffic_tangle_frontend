part of '../section_select_view.dart';

mixin SectionSelectViewMixin on State<SectionSelectView> {
  SectionSelectBloc get _bloc => context.read<SectionSelectBloc>();

  void onStateChanged(BuildContext context, SectionSelectState state) {
    if (state is SectionSelectLoaded && state.nav != null) {
      final nav = state.nav!;
      switch (nav.kind) {
        case SectionSelectNavKind.play:
          unawaited(
            LivesGate.play(
              context,
              () => context.push(
                RoutePaths.game.path,
                extra: GameArgs.play(nav.level),
              ),
            ),
          );
        case SectionSelectNavKind.locked:
          final required = state.highestUnlockedLevel;
          unawaited(
            AppDialogs.instance.showLevelLocked(
              context,
              lockedLevel: nav.level,
              requiredLevel: required,
              onPlay: () => LivesGate.play(
                context,
                () => context.push(
                  RoutePaths.game.path,
                  extra: GameArgs.play(required),
                ),
              ),
            ),
          );
      }
    }
    if (state is SectionSelectError) {
      AppSnackbar.show(
        context: context,
        text: LocaleKeys.common_unexpected_error.tr(),
        type: SnackBarType.failure,
      );
    }
  }

  void onLevelTap(int level) => _bloc.add(SectionSelectLevelTapped(level));

  void onRetry() => _bloc.add(const SectionSelectStarted());
}
