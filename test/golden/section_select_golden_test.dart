@Tags(['golden'])
library;

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:traffic_tangle/data/model/world/world.dart';
import 'package:traffic_tangle/presentation/section_select/bloc/section_select_bloc.dart';
import 'package:traffic_tangle/presentation/section_select/bloc/section_select_event.dart';
import 'package:traffic_tangle/presentation/section_select/bloc/section_select_state.dart';
import 'package:traffic_tangle/presentation/section_select/view/section_select_view.dart';

import 'support/golden_harness.dart';

class _MockSectionSelectBloc
    extends MockBloc<SectionSelectEvent, SectionSelectState>
    implements SectionSelectBloc {}

void main() {
  setUpAll(setUpGoldenEnvironment);

  testWidgets('section_select golden', (tester) async {
    final bloc = _MockSectionSelectBloc();
    // Referans: Dünya 1, 20 karonun hepsi tamamlanmış (dolu yıldız).
    final state = SectionSelectLoaded(
      worlds: const [
        World(number: 1, name: 'Güneşli Kasaba', firstLevel: 1),
      ],
      completedLevels: {for (var i = 1; i <= 20; i++) i},
      highestUnlockedLevel: 21,
      worldIndex: 0,
    );
    whenListen(
      bloc,
      Stream<SectionSelectState>.value(state),
      initialState: state,
    );
    await pumpGolden(
      tester,
      BlocProvider<SectionSelectBloc>.value(
        value: bloc,
        child: const SectionSelectView(),
      ),
    );
    await expectGolden(find.byType(MaterialApp), 'goldens/section_select.png');
    // Ana sayfa bölüm yolu kaydırılabilir (Figma 02 · Home).
    expectNoInvisibleBoxes(tester);
  });
}
