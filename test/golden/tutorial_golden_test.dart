@Tags(['golden'])
library;

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:traffic_tangle/domain/game/game_snapshot.dart';
import 'package:traffic_tangle/domain/game/level.dart';
import 'package:traffic_tangle/presentation/game/bloc/game_bloc.dart';
import 'package:traffic_tangle/presentation/game/bloc/game_event.dart';
import 'package:traffic_tangle/presentation/game/bloc/game_state.dart';
import 'package:traffic_tangle/presentation/game/view/game_view.dart';

import 'support/game_fixtures.dart';
import 'support/golden_harness.dart';

class _MockGameBloc extends MockBloc<GameEvent, GameState>
    implements GameBloc {}

void main() {
  setUpAll(setUpGoldenEnvironment);

  testWidgets('tutorial golden', (tester) async {
    final bloc = _MockGameBloc();
    final base = gameFixture(tutorialBoard(), tutorial: true);
    // Figma adım 1/3: kırmızı araç sağdaki kırmızı kapıya sürüklenir.
    final red = base.snapshot.cars.firstWhere((c) => c.color == CarColor.red);
    final state = base.copyWith(
      tutorialHint: GameHint(
        car: red.id,
        color: CarColor.red,
        direction: HintDirection.right,
        cells: 3,
        exits: true,
        gate: base.snapshot.gates
            .firstWhere((g) => g.gate.color == CarColor.red)
            .gate,
      ),
    );
    whenListen(bloc, Stream<GameState>.value(state), initialState: state);
    await pumpGolden(
      tester,
      Builder(
        builder: (context) => MediaQuery(
          // Figma karesi el hareketinin başlangıç anı.
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: BlocProvider<GameBloc>.value(
            value: bloc,
            child: const GameView(),
          ),
        ),
      ),
      size: const Size(430, 1092),
    );
    await expectGolden(find.byType(MaterialApp), 'goldens/tutorial.png');
    expectNoInvisibleBoxes(tester);
  });
}
