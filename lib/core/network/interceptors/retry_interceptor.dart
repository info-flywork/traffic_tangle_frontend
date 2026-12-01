import 'dart:math';

import 'package:dio/dio.dart';

/// Okuma isteklerinde (GET) geçici ağ hatasını sessizce toparlar
/// (skill: flutter-data-layer): bağlantı kopması, zaman aşımı, 502 / 503 / 504
/// → 2 deneme daha (≈300 ms, ≈900 ms + rastgele). Yazma istekleri (POST /
/// PATCH / DELETE) yalnızca `Idempotency-Key` taşıyorsa tekrarlanır
/// (NetworkManager ekler; backend ikinci kopyayı işlemez).
///
/// Toplam süre sınırı ([budget], varsayılan 8 sn): ilk istekten bu yana geçen
/// süre + bekleme sınırı aşacaksa yeniden denenmez — kötü ağda hata 46 sn değil
/// en geç ~10 sn'de görünür, kullanıcı "Tekrar dene" ile kendisi karar verir.
class RetryInterceptor extends Interceptor {
  RetryInterceptor(
    this._dio, {
    this.retries = 2,
    this.budget = const Duration(seconds: 8),
    Future<void> Function(Duration)? wait,
    DateTime Function()? now,
  }) : _wait = wait ?? Future<void>.delayed,
       _now = now ?? DateTime.now;

  final Dio _dio;
  final int retries;
  final Duration budget;
  final Future<void> Function(Duration) _wait;
  final DateTime Function() _now;
  final _random = Random();

  static const _attemptKey = 'f2f_retry_attempt';
  static const _startKey = 'f2f_retry_start';

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.extra[_startKey] ??= _now().millisecondsSinceEpoch;
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    final attempt = (options.extra[_attemptKey] as int?) ?? 0;
    if (!_retryable(err) || attempt >= retries) return handler.next(err);
    final pause = Duration(
      milliseconds: 300 * pow(3, attempt).toInt() + _random.nextInt(150),
    );
    final start = options.extra[_startKey] as int?;
    if (start != null) {
      final spent = Duration(
        milliseconds: _now().millisecondsSinceEpoch - start,
      );
      if (spent + pause > budget) return handler.next(err);
    }
    await _wait(pause);
    options.extra[_attemptKey] = attempt + 1;
    try {
      handler.resolve(await _dio.fetch<dynamic>(options));
    } on DioException catch (e) {
      handler.next(e);
    }
  }

  bool _retryable(DioException e) {
    final method = e.requestOptions.method.toUpperCase();
    // Yazma isteği yalnızca Idempotency-Key varsa tekrarlanır (backend ikinci
    // kopyayı işlemez); yoksa çift kayıt riski
    final idempotent = e.requestOptions.headers.containsKey('Idempotency-Key');
    if (method != 'GET' && method != 'HEAD' && !idempotent) return false;
    if (CancelToken.isCancel(e)) return false;
    return switch (e.type) {
      DioExceptionType.connectionError ||
      DioExceptionType.connectionTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.sendTimeout => true,
      DioExceptionType.badResponse => const {
        502,
        503,
        504,
      }.contains(e.response?.statusCode),
      _ => false,
    };
  }
}
