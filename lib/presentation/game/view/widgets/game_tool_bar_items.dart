part of '../game_view.dart';

/// Araçlar oyun evresine göre etkindir.
bool _toolsActive(GameReady state) =>
    state.phase == GamePhase.intro ||
    state.phase == GamePhase.playing ||
    state.phase == GamePhase.colorPicking ||
    state.phase == GamePhase.wandPicking;

/// Stok bitince: oyun duraklar, mağaza açılır (dönünce stok güncellenir).
void _openStore(BuildContext context) {
  context.read<GameBloc>().add(const GamePauseTapped());
  context.push(RoutePaths.store.path);
}

class _FreezeTool extends StatelessWidget {
  const _FreezeTool({required this.state});

  final GameReady state;

  @override
  Widget build(BuildContext context) {
    final image = Assets.images.imgBoostFreeze;
    final label = LocaleKeys.game_tool_freeze_label.tr();
    final bloc = context.read<GameBloc>();
    return _BoosterTile(
      key: const Key('game_tool_freeze'),
      image: image,
      label: label,
      pill: _StockPill(state.freezeCount),
      dimmed: state.freezeCount == 0,
      onTap: !_toolsActive(state)
          ? null
          : state.freezeCount > 0
          ? () => bloc.add(const GameFreezeTapped())
          : () => _openStore(context),
    );
  }
}

class _WandTool extends StatelessWidget {
  const _WandTool({required this.state});

  final GameReady state;

  @override
  Widget build(BuildContext context) {
    final image = Assets.images.imgBoostWand;
    final label = LocaleKeys.game_tool_magic_label.tr();
    final bloc = context.read<GameBloc>();
    return _BoosterTile(
      image: image,
      label: label,
      pill: _StockPill(state.wandCount),
      dimmed: state.wandCount == 0,
      highlighted: state.phase == GamePhase.wandPicking,
      onTap: !_toolsActive(state)
          ? null
          : state.wandCount > 0
          ? () => bloc.add(const GameMagicWandTapped())
          : () => _openStore(context),
    );
  }
}

class _ColorBoxTool extends StatelessWidget {
  const _ColorBoxTool({required this.state});

  final GameReady state;

  @override
  Widget build(BuildContext context) {
    final image = Assets.images.imgBoostColorbox;
    final label = LocaleKeys.game_tool_color_label.tr();
    final bloc = context.read<GameBloc>();
    return _BoosterTile(
      image: image,
      label: label,
      pill: _StockPill(state.colorBoxCount),
      highlighted: state.phase == GamePhase.colorPicking,
      onTap: !_toolsActive(state)
          ? null
          : state.colorBoxCount > 0
          ? () => bloc.add(const GameColorBoxTapped())
          : () => _openStore(context),
    );
  }
}

class _HintTool extends StatelessWidget {
  const _HintTool({required this.state});

  final GameReady state;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<GameBloc>();
    return _BoosterTile(
      image: Assets.images.imgBoostHint,
      label: LocaleKeys.game_tool_hint_label.tr(),
      pill: _StockPill(state.hintCount),
      onTap: !_toolsActive(state)
          ? null
          // İlk bölümlerde ipucu ücretsiz (fiyat 0).
          : state.hintCount > 0 || state.hintPrice == 0
          ? () => bloc.add(const GameHintTapped())
          : () => _openStore(context),
    );
  }
}
