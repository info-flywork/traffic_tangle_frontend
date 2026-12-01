part of '../game_view.dart';

/// Figma Popup · Yetersiz Altın (ipucu için).
class _HintNoCoinModal extends StatelessWidget {
  const _HintNoCoinModal({required this.state});

  final GameReady state;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<GameBloc>();
    return _ModalBody(
      header: AppPopupHeader(
        art: Assets.images.imgStoreCoinsS.image(fit: BoxFit.contain),
        title: LocaleKeys.game_no_coin_title.tr(),
        body: LocaleKeys.game_no_coin_body.tr(
          args: ['${state.cardPrice}', '${state.coins}'],
        ),
      ),
      middle: _BalancePill(have: state.coins, need: state.cardPrice),
      buttons: [
        AppPopupButton(
          label: LocaleKeys.game_cta_continue.tr(),
          style: AppPopupButtonStyle.secondary,
          onTap: () => bloc.add(const GameCardClosed()),
        ),
      ],
    );
  }
}

/// "Bakiye 180 / 300" hapı.
class _BalancePill extends StatelessWidget {
  const _BalancePill({required this.have, required this.need});

  final int have;
  final int need;

  @override
  Widget build(BuildContext context) {
    final text = AppTextStyles.body15Bold.copyWith(
      fontWeight: FontWeight.w800,
      color: const Color(0xFF1C1C1E),
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 5, 12, 5),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F2F7),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          Text(
            LocaleKeys.game_balance.tr(),
            style: text.copyWith(
              fontSize: 12,
              color: const Color(0xFF8E8E93),
            ),
          ),
          Assets.images.imgCoin.image(width: 18, height: 18),
          Text('$have / $need', style: text),
        ],
      ),
    );
  }
}

/// İpucu yok kartı.
class _HintNoneModal extends StatelessWidget {
  const _HintNoneModal();

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<GameBloc>();
    return _ModalBody(
      header: AppPopupHeader(
        art: Assets.images.imgBoostHint.image(fit: BoxFit.contain),
        title: LocaleKeys.game_none_title.tr(),
        body: LocaleKeys.game_none_body.tr(),
      ),
      buttons: [
        AppPopupButton(
          label: LocaleKeys.game_none_restart.tr(),
          onTap: () => bloc.add(const GameRestarted()),
        ),
        AppPopupButton(
          label: LocaleKeys.game_cta_continue.tr(),
          style: AppPopupButtonStyle.secondary,
          onTap: () => bloc.add(const GameCardClosed()),
        ),
      ],
    );
  }
}
