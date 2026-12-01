@Tags(['golden'])
library;

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:traffic_tangle/core/dialogs/app_dialogs.dart';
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

  testWidgets('section_locked golden', (tester) async {
    final bloc = _MockSectionSelectBloc();
    // Referans: Dünya 1, 1–8 tamamlandı, 9 açık; Bölüm 12 kilitli uyarısı.
    final state = SectionSelectLoaded(
      worlds: const [
        World(number: 1, name: 'Güneşli Kasaba', firstLevel: 1),
      ],
      completedLevels: {for (var i = 1; i <= 8; i++) i},
      highestUnlockedLevel: 9,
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
    unawaited(
      AppDialogs.instance.showLevelLocked(
        tester.element(find.byType(SectionSelectView)),
        lockedLevel: 12,
        requiredLevel: 9,
        onPlay: () {},
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await expectGolden(find.byType(MaterialApp), 'goldens/section_locked.png');
    // Ana sayfa bölüm yolu kaydırılabilir (Figma 02 · Home).
    expectNoInvisibleBoxes(tester);
  });
}
