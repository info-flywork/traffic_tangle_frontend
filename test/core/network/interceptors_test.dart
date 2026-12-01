import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traffic_tangle/core/network/interceptors/etag_interceptor.dart';
import 'package:traffic_tangle/core/network/interceptors/retry_interceptor.dart';
import 'package:traffic_tangle/core/network/interceptors/timing_interceptor.dart';
import 'package:traffic_tangle/core/network/network_exception.dart';
import 'package:traffic_tangle/core/network/network_manager.dart';
import 'package:traffic_tangle/core/utils/enum/request_type.dart';

/// Sunucuyu taklit eden adaptör: sırayla verilen cevapları döner.
class _Fake implements HttpClientAdapter {
  _Fake(this.replies);
  final List<ResponseBody Function(RequestOptions)> replies;
  final seen = <RequestOptions>[];
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    seen.add(options);
    return replies[seen.length - 1](options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(String body, {int status = 200, String? etag}) =>
    ResponseBody.fromString(
      body,
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
        if (etag != null) 'etag': [etag],
      },
    );

void main() {
  test('Retry: GET geçici hatada yeniden denenir; POST denenmez', () async {
    final dio = Dio(BaseOptions(baseUrl: 'http://x'));
    final fake = _Fake([
      (_) => _json('{}', status: 503),
      (_) => _json('{"ok":true}'),
      (_) => _json('{}', status: 503),
    ]);
    dio
      ..httpClientAdapter = fake
      ..interceptors.add(RetryInterceptor(dio, wait: (_) async {}));
    final r = await dio.get<Map<String, dynamic>>('/a');
    expect(r.data, {'ok': true});
    expect(fake.seen.length, 2);
    await expectLater(dio.post<dynamic>('/b'), throwsA(isA<DioException>()));
    expect(fake.seen.length, 3, reason: 'yazma isteği tekrarlanmaz');
  });

  test('ETag: ikinci istekte If-None-Match; 304 → son gövde', () async {
    final dio = Dio(BaseOptions(baseUrl: 'http://x'));
    final fake = _Fake([
      (_) => _json('{"v":1}', etag: 'W/"1"'),
      (o) => o.headers['If-None-Match'] == 'W/"1"'
          ? _json('', status: 304)
          : _json('{"v":2}'),
    ]);
    dio
      ..httpClientAdapter = fake
      ..interceptors.add(EtagInterceptor());
    expect((await dio.get<dynamic>('/s')).data, {'v': 1});
    final second = await dio.get<dynamic>('/s');
    expect(second.data, {'v': 1});
    expect(second.statusCode, 200);
  });

  test('Retry: toplam süre sınırı aşılacaksa yeniden denemez', () async {
    var clock = DateTime(2026);
    final dio = Dio(BaseOptions(baseUrl: 'http://x'));
    final fake = _Fake([
      (_) {
        clock = clock.add(const Duration(seconds: 9)); // yavaş ağ
        return _json('{}', status: 503);
      },
      (_) => _json('{"ok":true}'),
    ]);
    dio
      ..httpClientAdapter = fake
      ..interceptors.add(
        RetryInterceptor(dio, wait: (_) async {}, now: () => clock),
      );
    await expectLater(dio.get<dynamic>('/a'), throwsA(isA<DioException>()));
    expect(fake.seen.length, 1, reason: '8 sn bütçe aşıldı → hemen hata');
  });

  test(
    'Timing: her isteğin yolu, durumu ve Server-Timing kaydedilir',
    () async {
      TimingInterceptor.clear();
      final dio = Dio(BaseOptions(baseUrl: 'http://x'))
        ..httpClientAdapter = _Fake([
          (_) => ResponseBody.fromString(
            '{}',
            200,
            headers: {
              Headers.contentTypeHeader: ['application/json'],
              'server-timing': ['db;dur=12'],
            },
          ),
        ])
        ..interceptors.add(TimingInterceptor(log: false));
      await dio.get<dynamic>('/cvs');
      final t = TimingInterceptor.recent.single;
      expect((t.method, t.path, t.status), ('GET', '/cvs', 200));
      expect(t.serverTiming, 'db;dur=12');
    },
  );

  test('İptal: CancelToken → RequestCancelledException (hata değil)', () async {
    final dio = Dio(BaseOptions(baseUrl: 'http://x'))
      ..httpClientAdapter = _Fake([(_) => _json('{"status":"ok"}')]);
    final token = CancelToken()..cancel();
    await expectLater(
      NetworkManager(dio).sendVoid(
        path: '/a',
        method: RequestType.get,
        cancelToken: token,
      ),
      throwsA(isA<RequestCancelledException>()),
    );
  });

  test('Yazma: Idempotency-Key ile geçici hatada yeniden denenir, '
      'anahtar aynı kalır', () async {
    final dio = Dio(BaseOptions(baseUrl: 'http://x'));
    final fake = _Fake([
      (_) => _json('{}', status: 503),
      (_) => _json('{"status":"success","data":null}'),
    ]);
    dio
      ..httpClientAdapter = fake
      ..interceptors.add(RetryInterceptor(dio, wait: (_) async {}));
    await NetworkManager(
      dio,
    ).sendVoid(path: '/notes', method: RequestType.post);
    expect(fake.seen, hasLength(2));
    final keys = fake.seen.map((o) => o.headers['Idempotency-Key']).toSet();
    expect(
      keys,
      hasLength(1),
      reason: 'aynı anahtar → backend ikinciyi işlemez',
    );
    expect(keys.single, isA<String>());
  });

  test('Timing.rounds: paralel istekler tek tur, zincir iki tur', () {
    final t0 = DateTime(2026);
    ApiTiming at(int startMs, int ms) => ApiTiming(
      method: 'GET',
      path: '/x',
      status: 200,
      duration: Duration(milliseconds: ms),
      startedAt: t0.add(Duration(milliseconds: startMs)),
    );
    expect(TimingInterceptor.rounds([at(0, 200), at(5, 150)]), 1);
    expect(TimingInterceptor.rounds([at(0, 200), at(210, 100)]), 2);
    expect(TimingInterceptor.rounds([]), 0);
  });
}
