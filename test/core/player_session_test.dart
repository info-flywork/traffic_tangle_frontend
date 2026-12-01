import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:traffic_tangle/core/auth/auth_gateway.dart';
import 'package:traffic_tangle/core/network/network_exception.dart';
import 'package:traffic_tangle/core/network/network_status.dart';
import 'package:traffic_tangle/core/session/player_session.dart';
import 'package:traffic_tangle/core/session/session_manager.dart';
import 'package:traffic_tangle/core/store/mutation_queue.dart';
import 'package:traffic_tangle/data/model/auth/sync_result.dart';
import 'package:traffic_tangle/data/repository/progress_repository.dart';

class _MockSession extends Mock implements SessionManager {}

class _MockAuth extends Mock implements AuthGateway {}

class _MockProgress extends Mock implements ProgressRepository {}

class _MockQueue extends Mock implements MutationQueue {}

class _MockStatus extends Mock implements NetworkStatus {}

void main() {
  late _MockSession session;
  late _MockAuth auth;
  late _MockProgress progress;
  late _MockQueue queue;
  late _MockStatus status;
  late StreamController<void> reconnected;
  late StreamController<String> unauthorized;
  bool Function()? gate;

  setUpAll(
    () => registerFallbackValue(
      () async => const AuthUser(uid: 'x', provider: 'device'),
    ),
  );

  setUp(() {
    session = _MockSession();
    auth = _MockAuth();
    progress = _MockProgress();
    queue = _MockQueue();
    status = _MockStatus();
    reconnected = StreamController<void>.broadcast();
    unauthorized = StreamController<String>.broadcast();
    when(() => status.reconnected).thenAnswer((_) => reconnected.stream);
    when(() => session.unauthorized).thenAnswer((_) => unauthorized.stream);
    when(() => session.backendUserId).thenReturn(null);
    when(() => queue.flush()).thenAnswer((_) async {});
    when(() => progress.syncFromServer()).thenAnswer((_) async {});
    when(() => queue.canSend = any()).thenAnswer(
      (i) => gate = i.positionalArguments.first as bool Function()?,
    );
  });

  PlayerSession build() =>
      PlayerSession(session, auth, progress, queue, status);

  test('ilk açılış: sessiz cihaz girişi → kuyruk → eşitleme', () async {
    when(() => session.restore()).thenAnswer((_) async => false);
    when(() => session.signIn(any())).thenAnswer(
      (_) async => const SyncResult(user: SyncUser(id: 'u1'), created: true),
    );
    await build().start();
    verifyInOrder([
      () => session.restore(),
      () => session.signIn(any()),
      () => queue.flush(),
      () => progress.syncFromServer(),
    ]);
  });

  test('kayıtlı oturum: yeniden giriş yok', () async {
    when(() => session.restore()).thenAnswer((_) async => true);
    await build().start();
    verifyNever(() => session.signIn(any()));
    verify(() => progress.syncFromServer()).called(1);
  });

  test('ağ yok: hata fırlatmaz, oyun yerelde sürer; internet dönünce '
      'yeniden dener', () async {
    when(() => session.restore()).thenAnswer((_) async => false);
    when(
      () => session.signIn(any()),
    ).thenThrow(const NetworkException('çevrimdışı'));
    await build().start();
    verifyNever(() => progress.syncFromServer());

    when(() => session.signIn(any())).thenAnswer(
      (_) async => const SyncResult(user: SyncUser(id: 'u1'), created: true),
    );
    reconnected.add(null);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    verify(() => progress.syncFromServer()).called(1);
  });

  test('kuyruk oturum açılmadan göndermez', () {
    when(() => session.isSignedIn).thenReturn(false);
    build();
    expect(gate?.call(), isFalse);
    when(() => session.isSignedIn).thenReturn(true);
    expect(gate?.call(), isTrue);
  });
}
