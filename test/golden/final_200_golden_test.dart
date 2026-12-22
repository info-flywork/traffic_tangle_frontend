@Tags(['golden'])
library;

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:traffic_tangle/data/model/progress/level_result.dart';
import 'package:traffic_tangle/data/model/progress/result_kind.dart';
import 'package:traffic_tangle/presentation/level_complete/bloc/level_complete_bloc.dart';
import 'package:traffic_tangle/presentation/level_complete/bloc/level_complete_event.dart';
import 'package:traffic_tangle/presentation/level_complete/bloc/level_complete_state.dart';
import 'package:traffic_tangle/presentation/level_complete/view/level_complete_view.dart';

import 'support/golden_harness.dart';

class _MockLevelCompleteBloc
    extends MockBloc<LevelCompleteEvent, LevelCompleteState>
    implements LevelCompleteBloc {}

void main() {
  setUpAll(setUpGoldenEnvironment);

  testWidgets('final_200 golden', (tester) async {
    final bloc = _MockLevelCompleteBloc();
    // TODO(f2f): referanstaki (.f2f/ref/final_200.png) içeriği taşıyan state — mock JSON = Figma
    const result = LevelResult(
      levelNumber: 200,
      movesUsed: 20,
      coinBalance: 1405,
      kind: ResultKind.finale,
      finaleBonus: 1000,
    );
    final state = LevelCompleteReady(
      result: result,
      previousBalance: result.coinBalance - 1005,
    );
    whenListen(
      bloc,
      Stream<LevelCompleteState>.value(state),
      initialState: state,
    );
    // Altınlar uçarken değil, sayım bittiğindeki hal çekilir.
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(
      tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
    );
    await pumpGolden(
      tester,
      BlocProvider<LevelCompleteBloc>.value(
        value: bloc,
        child: const LevelCompleteView(),
      ),
      safeArea: const EdgeInsets.only(top: 54),
    );
    await expectGolden(find.byType(MaterialApp), 'goldens/final_200.png');
    expectFitsOnePage(tester);
    expectNoInvisibleBoxes(tester);
  });
}
