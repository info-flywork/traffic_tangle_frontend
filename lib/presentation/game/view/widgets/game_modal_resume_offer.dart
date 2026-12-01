part of '../game_view.dart';

/// Kayıtlı oyunu devam ettirme teklifi.
class _ResumeOfferModal extends StatelessWidget {
  const _ResumeOfferModal({required this.state});

  final GameReady state;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<GameBloc>();
    final snap = state.snapshot;
    return _ModalBody(
      header: AppPopupHeader(
        art: Assets.images.imgPopPause.image(fit: BoxFit.contain),
        title: LocaleKeys.game_resume_title.tr(),
        body: LocaleKeys.game_resume_body.tr(
          args: [
            '${snap.levelNumber}',
            '${snap.movesUsed}',
            '${snap.carsExited}',
          ],
        ),
      ),
      buttons: [
        AppPopupButton(
          label: LocaleKeys.game_resume_continue.tr(),
          style: AppPopupButtonStyle.game,
          onTap: () => bloc.add(const GameResumeSavedTapped()),
        ),
        AppPopupButton(
          label: LocaleKeys.game_resume_restart.tr(),
          onTap: () => bloc.add(const GameRestarted()),
        ),
        AppPopupButton(
          label: LocaleKeys.game_cta_return_city.tr(),
          style: AppPopupButtonStyle.secondary,
          onTap: () => bloc.add(const GameCityTapped()),
        ),
      ],
    );
  }
}
