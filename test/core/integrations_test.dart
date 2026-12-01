import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traffic_tangle/core/auth/auth_gateway.dart';
import 'package:traffic_tangle/core/auth/mock_auth_gateway.dart';
import 'package:traffic_tangle/core/network/interceptors/firebase_token_interceptor.dart';
import 'package:traffic_tangle/core/network/network_exception.dart';
import 'package:traffic_tangle/core/network/network_manager.dart';
import 'package:traffic_tangle/core/purchases/purchase_service.dart';
import 'package:traffic_tangle/core/session/session_manager.dart';
import 'package:traffic_tangle/data/model/billing/entitlements.dart';

/// Yolu ve yöntemi verilen cevaplarla yanıtlayan sahte sunucu.
class FakeServer extends Interceptor {
  FakeServer(this.routes);

  final Map<String, (int, Object?)> routes;
  final calls = <String>[];
  final tokens = <String?>[];

  @override
  void onRequest(RequestOptions o, RequestInterceptorHandler h) {
    final key = '${o.method} ${o.path}';
    calls.add(key);
    tokens.add(o.headers['Authorization'] as String?);
    final (status, body) = routes[key] ?? (404, {'status': 'error'});
    final res = Response<dynamic>(
      requestOptions: o,
      statusCode: status,
      data: body,
    );
    if (status >= 400) {
      h.reject(
        DioException.badResponse(
          statusCode: status,
          requestOptions: o,
          response: res,
        ),
        true,
      );
    } else {
      h.resolve(res);
    }
  }
}

class RecordingHook implements SessionHook {
  final events = <String>[];

  @override
  Future<void> onSignedIn(String backendUserId) async =>
      events.add('in:$backendUserId');

  @override
  Future<void> onSignedOut() async => events.add('out');
}

/// Token'ı sayan sahte kimlik (zorla yenilemede farklı token döner).
class CountingAuth extends MockAuthGateway {
  CountingAuth()
    : super(
        initialUser: const AuthUser(uid: 'u1', provider: 'google'),
      );
  int refreshes = 0;

  @override
  Future<String?> idToken({bool forceRefresh = false}) async {
    if (forceRefresh) refreshes++;
    return 'token-$refreshes';
  }
}

/// Yenileme biraz sürer: paralel 401'ler aynı yenilemeye denk gelsin.
class _SlowRefreshAuth extends CountingAuth {
  @override
  Future<String?> idToken({bool forceRefresh = false}) async {
    if (forceRefresh) {
      refreshes++;
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    return 'token-$refreshes';
  }
}

Map<String, Object?> ok(Object? data) => {
  'status': 'success',
  'message': 'ok',
  'data': data,
};

void main() {
  group('SessionManager', () {
    test('giriş → /auth/sync → kancalara backend kimliği', () async {
      final server = FakeServer({
        'POST /auth/sync': (
          200,
          ok({
            'user': {'id': 'be-42', 'locale': 'tr'},
            'created': true,
          }),
        ),
      });
      final hook = RecordingHook();
      final auth = MockAuthGateway();
      final session = SessionManager(
        auth,
        NetworkManager(Dio()..interceptors.add(server)),
        hooks: [hook],
      );
      final r = await session.signIn(auth.signInWithGoogle);
      expect(r.userId, 'be-42');
      expect(r.isNew, isTrue);
      expect(session.backendUserId, 'be-42');
      expect(hook.events, ['in:be-42']);
      await session.signOut();
      expect(hook.events, ['in:be-42', 'out']);
      expect(auth.currentUser, isNull);
    });

    test('backend kaydı başarısızsa yarım oturum kalmaz', () async {
      final server = FakeServer({
        'POST /auth/sync': (503, {'status': 'error', 'code': 'UNAVAILABLE'}),
      });
      final auth = MockAuthGateway();
      final session = SessionManager(
        auth,
        NetworkManager(Dio()..interceptors.add(server)),
      );
      await expectLater(
        session.signIn(auth.signInWithApple),
        throwsA(isA<NetworkException>()),
      );
      expect(auth.currentUser, isNull);
    });

    test('açılışta: 401 → çıkış; 503 → kullanıcı içeride kalır', () async {
      Future<(bool, AuthUser?)> restoreWith(int status) async {
        final auth = MockAuthGateway(
          initialUser: const AuthUser(uid: 'x', provider: 'google'),
        );
        final server = FakeServer({
          'POST /auth/sync': (status, {'status': 'error'}),
        });
        final ok = await SessionManager(
          auth,
          NetworkManager(Dio()..interceptors.add(server)),
        ).restore();
        return (ok, auth.currentUser);
      }

      final (ok401, user401) = await restoreWith(401);
      expect(ok401, isFalse);
      expect(user401, isNull);
      final (ok503, user503) = await restoreWith(503);
      expect(ok503, isTrue);
      expect(user503, isNotNull);
    });
  });

  group('FirebaseTokenInterceptor', () {
    test('token eklenir; 401 → zorla yenile ve bir kez tekrar dene', () async {
      final auth = CountingAuth();
      var first = true;
      final retryServer = FakeServer({
        'GET /me': (200, ok({'id': 'me'})),
      });
      final dio = Dio()
        ..interceptors.add(
          FirebaseTokenInterceptor(auth, Dio()..interceptors.add(retryServer)),
        )
        ..interceptors.add(
          InterceptorsWrapper(
            onRequest: (o, h) {
              if (first) {
                first = false;
                return h.reject(
                  DioException.badResponse(
                    statusCode: 401,
                    requestOptions: o,
                    response: Response<dynamic>(
                      requestOptions: o,
                      statusCode: 401,
                      data: {'code': 'INVALID_TOKEN'},
                    ),
                  ),
                  true,
                );
              }
              h.next(o);
            },
          ),
        );
      final res = await dio.get<dynamic>('/me');
      expect(res.statusCode, 200);
      expect(auth.refreshes, 1);
      expect(retryServer.tokens.single, 'Bearer token-1');
    });

    test('aynı anda 3 istek 401 alırsa token TEK kez yenilenir', () async {
      final auth = _SlowRefreshAuth();
      final retryServer = FakeServer({'GET /a': (200, ok(1))});
      final rejected = <String>{};
      final dio = Dio()
        ..interceptors.add(
          FirebaseTokenInterceptor(auth, Dio()..interceptors.add(retryServer)),
        )
        ..interceptors.add(
          InterceptorsWrapper(
            onRequest: (o, h) {
              final id = '${o.queryParameters['n']}';
              if (rejected.add(id)) {
                return h.reject(
                  DioException.badResponse(
                    statusCode: 401,
                    requestOptions: o,
                    response: Response<dynamic>(
                      requestOptions: o,
                      statusCode: 401,
                      data: {'code': 'INVALID_TOKEN'},
                    ),
                  ),
                  true,
                );
              }
              h.next(o);
            },
          ),
        );
      final results = await Future.wait([
        for (var n = 0; n < 3; n++)
          dio.get<dynamic>('/a', queryParameters: {'n': n}),
      ]);
      expect(results.map((r) => r.statusCode), [200, 200, 200]);
      expect(auth.refreshes, 1);
    });

    test(
      'silinen hesap → yeniden denemeden çıkış sinyali; 503 → sinyal yok',
      () async {
        final signals = <String>[];
        Future<void> call(int status, Object body) async {
          final server = FakeServer({'GET /x': (status, body)});
          final dio = Dio()
            ..interceptors.add(
              FirebaseTokenInterceptor(
                CountingAuth(),
                Dio(),
                onUnauthorized: signals.add,
              ),
            )
            ..interceptors.add(server);
          await expectLater(
            dio.get<dynamic>('/x'),
            throwsA(isA<DioException>()),
          );
        }

        await call(401, {'code': 'ACCOUNT_DELETED'});
        expect(signals, ['ACCOUNT_DELETED']);
        await call(503, {'code': 'AUTH_UNAVAILABLE'});
        expect(signals, [
          'ACCOUNT_DELETED',
        ], reason: 'altyapı hatası oturumu kapatmaz');
      },
    );
  });

  test('Entitlements: sunucu yanıtından', () {
    final e = Entitlements.fromJson(const {
      'is_premium': true,
      'entitlements': [
        {'id': 'premium', 'expires_at': null},
      ],
    });
    expect(e.premium, isTrue);
    expect(e.active, ['premium']);
    expect(Entitlements.fromJson(const {}), Entitlements.none);
  });

  test(
    'MockPurchaseService: paywall → premium; çıkış → premium düşer',
    () async {
      final p = MockPurchaseService();
      expect(await p.showPaywallIfNeeded(), PaywallOutcome.purchased);
      expect(p.isPremium, isTrue);
      expect(await p.showPaywallIfNeeded(), PaywallOutcome.notPresented);
      await p.onSignedOut();
      expect(p.isPremium, isFalse);
    },
  );
}
