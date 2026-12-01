@Tags(['golden'])
library;

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:traffic_tangle/presentation/splash/bloc/splash_bloc.dart';
import 'package:traffic_tangle/presentation/splash/bloc/splash_event.dart';
import 'package:traffic_tangle/presentation/splash/bloc/splash_state.dart';
import 'package:traffic_tangle/presentation/splash/view/splash_view.dart';

import 'support/golden_harness.dart';

class _MockSplashBloc extends MockBloc<SplashEvent, SplashState>
    implements SplashBloc {}

void main() {
  setUpAll(setUpGoldenEnvironment);

  testWidgets('screen_01_01_splash_typewriter golden', (tester) async {
    final bloc = _MockSplashBloc();
    // Referans: yazı tam görünür (durağan kare)
    const state = SplashReady();
    whenListen(bloc, const Stream<SplashState>.empty(), initialState: state);
    await pumpGolden(
      tester,
      BlocProvider<SplashBloc>.value(value: bloc, child: const SplashView()),
    );
    await expectGolden(
      find.byType(MaterialApp),
      'goldens/screen_01_01_splash_typewriter.png',
    );
    expectFitsOnePage(tester);
    expectNoInvisibleBoxes(tester);
  });
}
