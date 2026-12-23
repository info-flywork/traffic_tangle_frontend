import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:traffic_tangle/presentation/splash/bloc/splash_bloc.dart';
import 'package:traffic_tangle/presentation/splash/bloc/splash_event.dart';
import 'package:traffic_tangle/presentation/splash/bloc/splash_state.dart';
import 'package:traffic_tangle/presentation/splash/view/splash_view.dart';

class _MockSplashBloc extends MockBloc<SplashEvent, SplashState>
    implements SplashBloc {}

void main() {
  testWidgets('yazı 2 sn sonunda bitti der, erken demez', (tester) async {
    final bloc = _MockSplashBloc();
    whenListen(
      bloc,
      const Stream<SplashState>.empty(),
      initialState: const SplashAnimating(),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider<SplashBloc>.value(
          value: bloc,
          child: const SplashView(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 1900));
    verifyNever(() => bloc.add(const SplashAnimationFinished()));
    await tester.pump(const Duration(milliseconds: 200));
    verify(() => bloc.add(const SplashAnimationFinished())).called(1);
  });

  testWidgets('hazır durumda yazı beklemeden tam görünür', (tester) async {
    final bloc = _MockSplashBloc();
    whenListen(
      bloc,
      const Stream<SplashState>.empty(),
      initialState: const SplashReady(),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider<SplashBloc>.value(
          value: bloc,
          child: const SplashView(),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 3));
    verifyNever(() => bloc.add(const SplashAnimationFinished()));
    expect(tester.takeException(), isNull);
  });
}
