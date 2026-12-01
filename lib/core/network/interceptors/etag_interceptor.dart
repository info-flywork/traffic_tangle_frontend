import 'package:dio/dio.dart';

/// Koşullu GET (skill: flutter-data-layer): sunucunun ETag'i saklanır, sonraki
/// istekte `If-None-Match` gönderilir; veri değişmediyse sunucu gövdesiz 304
/// döner ve son gövde yeniden kullanılır (mobil veri ~0). Bellekte, son 100 uç.
class EtagInterceptor extends Interceptor {
  EtagInterceptor({this.max = 100});

  final int max;
  final _cache = <String, ({String etag, dynamic body})>{};

  String _key(RequestOptions o) =>
      '${o.uri}|${o.headers['Authorization'] ?? ''}';

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (options.method.toUpperCase() == 'GET') {
      final hit = _cache[_key(options)];
      if (hit != null) options.headers['If-None-Match'] = hit.etag;
    }
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    final o = response.requestOptions;
    final etag = response.headers.value('etag');
    if (o.method.toUpperCase() == 'GET' && etag != null) {
      final key = _key(o);
      _cache
        ..remove(key)
        ..[key] = (etag: etag, body: response.data);
      while (_cache.length > max) {
        _cache.remove(_cache.keys.first);
      }
    }
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final hit = _cache[_key(err.requestOptions)];
    if (err.response?.statusCode == 304 && hit != null) {
      return handler.resolve(
        Response<dynamic>(
          requestOptions: err.requestOptions,
          statusCode: 200,
          data: hit.body,
        ),
      );
    }
    handler.next(err);
  }

  /// Çıkışta (kullanıcıya ait gövdeler).
  void clear() => _cache.clear();
}
