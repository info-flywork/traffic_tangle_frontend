import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traffic_tangle/core/auth/auth_gateway.dart';
import 'package:traffic_tangle/core/auth/device_auth_gateway.dart';

/// Sahte backend: /auth/device ve /auth/refresh (zarf: {status, message, data}).
class _FakeBackend extends Interceptor {
  final calls = <String>[];
  int _n = 0;
  bool refreshRejects = false;
  bool offline = false;
  int expiresIn = 3600;
  String? lastDeviceId;

  String _jwt() {
    String b(Object o) =>
        base64Url.encode(utf8.encode(jsonEncode(o))).replaceAll('=', '');
    final exp = DateTime.now().millisecondsSinceEpoch ~/ 1000 + expiresIn;
    final payload = b({'sub': 'device:x', 'exp': exp, 'n': _n});
    return '${b({'alg': 'HS256'})}.$payload.sig';
  }

  @override
  void onRequest(RequestOptions o, RequestInterceptorHandler h) {
    calls.add(o.path);
    if (offline) {
      return h.reject(
        DioException(requestOptions: o, type: DioExceptionType.connectionError),
      );
    }
    _n++;
    if (o.path == '/auth/refresh' && refreshRejects) {
      return h.reject(
        DioException(
          requestOptions: o,
          response: Response(
            requestOptions: o,
            statusCode: 401,
            data: {'code': 'INVALID_TOKEN'},
          ),
        ),
      );
    }
    if (o.path == '/auth/device') {
      lastDeviceId = (o.data as Map)['device_id'] as String;
    }
    final data = <String, dynamic>{
      'access_token': _jwt(),
      'refresh_token': 'refresh-$_n-0123456789abcdef',
      'expires_in': expiresIn,
    };
    if (o.path == '/auth/device') data['user'] = {'id': 'user_1'};
    h.resolve(
      Response(
        requestOptions: o,
        statusCode: 200,
        data: {'status': 'success', 'message': 'ok', 'data': data},
      ),
    );
  }
}

void main() {
  late _FakeBackend backend;
  late Dio dio;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    DeviceAuthGateway.resetCache();
    backend = _FakeBackend();
    dio = Dio()..interceptors.add(backend);
  });

  test(
    'ilk giriş: cihaz kimliği üretilir; aynı cihaz aynı kimlikle döner',
    () async {
      final auth = DeviceAuthGateway(dio);
      expect(auth.currentUser, isNull);
      final u = await auth.signInAnonymously();
      expect(u.uid, 'user_1');
      expect(u.provider, 'device');
      final firstId = backend.lastDeviceId!;
      expect(firstId.length, greaterThanOrEqualTo(16));
      expect(await auth.idToken(), isNotNull);

      await auth.signOut();
      expect(auth.currentUser, isNull);
      await DeviceAuthGateway(dio).signInAnonymously();
      expect(
        backend.lastDeviceId,
        firstId,
        reason: 'çıkış cihaz kimliğini silmez',
      );
    },
  );

  test('kayıtlı oturum preload ile ilk karede hazır; ağ isteği yok', () async {
    await DeviceAuthGateway(dio).signInAnonymously();
    backend.calls.clear();
    await DeviceAuthGateway.preload();
    final again = DeviceAuthGateway(dio);
    expect(again.currentUser?.uid, 'user_1');
    expect(await again.signInAnonymously(), again.currentUser);
    expect(await again.idToken(), isNotNull);
    expect(backend.calls, isEmpty);
  });

  test(
    'yenileme: rotasyon; refresh 401 → aynı cihazla yeniden giriş',
    () async {
      backend.expiresIn = 10; // 30 sn eşiğinin altında → hep yenilenir
      final auth = DeviceAuthGateway(dio);
      await auth.signInAnonymously();
      backend.calls.clear();
      await auth.idToken();
      expect(backend.calls, ['/auth/refresh']);

      backend.refreshRejects = true;
      backend.calls.clear();
      expect(await auth.idToken(forceRefresh: true), isNotNull);
      expect(backend.calls, ['/auth/refresh', '/auth/device']);
    },
  );

  test(
    'ağ yok: eski token döner (oyun bekletilmez); girişte "network" hatası',
    () async {
      backend.expiresIn = 10;
      final auth = DeviceAuthGateway(dio);
      await auth.signInAnonymously();
      final old = await auth.idToken(forceRefresh: true);
      backend.offline = true;
      expect(await auth.idToken(forceRefresh: true), old);

      await auth.signOut();
      await expectLater(
        auth.signInAnonymously(),
        throwsA(isA<AuthFailure>().having((f) => f.code, 'code', 'network')),
      );
    },
  );

  test('Firebase yöntemleri yapılandırılmamış hatası verir', () async {
    final auth = DeviceAuthGateway(dio);
    await expectLater(
      auth.signInWithGoogle(),
      throwsA(
        isA<AuthFailure>().having((f) => f.code, 'code', 'not-configured'),
      ),
    );
  });
}
