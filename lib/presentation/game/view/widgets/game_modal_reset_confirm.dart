part of '../game_view.dart';

/// Sıfırlama onayı (Figma Çıkış Onayı kalıbı): Sıfırla · Vazgeç.
class _ResetConfirmModal extends StatelessWidget {
  const _ResetConfirmModal({required this.state});

  final GameReady state;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<GameBloc>();
    return _ModalBody(
      header: CandyHeader(
        art: Assets.images.imgPopExit.image(fit: BoxFit.contain),
        title: LocaleKeys.game_reset_title.tr(),
        body: LocaleKeys.game_reset_body.tr(
          args: ['${state.snapshot.movesUsed}'],
        ),
      ),
      buttons: [
        CandyButton(
          label: LocaleKeys.game_reset_confirm.tr(),
          symbol: Icons.refresh_rounded,
          style: AppPopupButtonStyle.danger,
          onTap: () => bloc.add(const GameRestarted()),
        ),
        CandyButton(
          label: LocaleKeys.game_reset_cancel.tr(),
          style: AppPopupButtonStyle.secondary,
          onTap: () => bloc.add(const GameCardClosed()),
        ),
      ],
    );
  }
}
