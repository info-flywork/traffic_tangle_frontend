part of '../game_view.dart';

/// Oyun içi güçlendirmeler.
class GameToolBar extends StatelessWidget {
  const GameToolBar({required this.state, super.key});

  final GameReady state;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 358),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Expanded(child: _FreezeTool(state: state)),
            Expanded(child: _WandTool(state: state)),
            Expanded(child: _ColorBoxTool(state: state)),
            Expanded(child: _HintTool(state: state)),
          ],
        ),
      ),
    );
  }
}
