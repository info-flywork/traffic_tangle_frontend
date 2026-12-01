part of '../game_view.dart';

/// Sıfırlama onayı (Figma Çıkış Onayı kalıbı): Sıfırla · Vazgeç.
class _ResetConfirmModal extends StatelessWidget {
  const _ResetConfirmModal({required this.state});

  final GameReady state;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<GameBloc>();
    return _ModalBody(
      header: AppPopupHeader(
        art: Assets.images.imgPopExit.image(fit: BoxFit.contain),
        title: LocaleKeys.game_reset_title.tr(),
        body: LocaleKeys.game_reset_body.tr(
          args: ['${state.snapshot.movesUsed}'],
        ),
      ),
      buttons: [
        AppPopupButton(
          label: LocaleKeys.game_reset_confirm.tr(),
          style: AppPopupButtonStyle.danger,
          onTap: () => bloc.add(const GameRestarted()),
        ),
        AppPopupButton(
          label: LocaleKeys.game_reset_cancel.tr(),
          style: AppPopupButtonStyle.secondary,
          onTap: () => bloc.add(const GameCardClosed()),
        ),
      ],
    );
  }
}
