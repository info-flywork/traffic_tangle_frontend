@Tags(['golden'])
library;

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:traffic_tangle/presentation/settings/bloc/settings_bloc.dart';
import 'package:traffic_tangle/presentation/settings/bloc/settings_event.dart';
import 'package:traffic_tangle/presentation/settings/bloc/settings_state.dart';
import 'package:traffic_tangle/presentation/settings/view/settings_view.dart';

import 'support/golden_harness.dart';

class _MockSettingsBloc extends MockBloc<SettingsEvent, SettingsState>
    implements SettingsBloc {}

void main() {
  setUpAll(setUpGoldenEnvironment);

  testWidgets('settings golden', (tester) async {
    final bloc = _MockSettingsBloc();
    const state = SettingsLoaded(
      version: '1.0.0',
    );
    whenListen(bloc, Stream<SettingsState>.value(state), initialState: state);
    await pumpGolden(
      tester,
      BlocProvider<SettingsBloc>.value(
        value: bloc,
        child: const SettingsView(),
      ),
    );
    await expectGolden(find.byType(MaterialApp), 'goldens/settings.png');
    expectFitsOnePage(tester);
    expectNoInvisibleBoxes(tester);
  });
}
