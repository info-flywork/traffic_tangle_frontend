import 'dart:async';

import 'package:dio/dio.dart';
import 'package:traffic_tangle/core/auth/auth_gateway.dart';

/// Her isteğe Firebase ID token'ı ekler. 401 → token zorla yenilenip istek BİR
/// KEZ tekrarlanır; yine 401 ise oturum gerçekten geçersizdir (`onUnauthorized`
/// → çıkış). 503 / ağ hatası oturumu KAPATMAZ.
///
/// Sıraya sokmaz (QueuedInterceptor değil): paralel istekler paralel gider —
/// token'ı Firebase SDK'sı zaten önbellekte tutar ve süresi dolmadan yeniler.
/// Aynı anda gelen 401'ler TEK yenilemeyi bekler (yenileme yarışı yok).
class FirebaseTokenInterceptor extends Interceptor {
  FirebaseTokenInterceptor(this._auth, this._retryDio, {this.onUnauthorized});

  final AuthGateway _auth;
  final Dio _retryDio;
  Future<String?>? _refreshing;

  /// Kalıcı 401 (hesap silindi / devre dışı / token iptal): AuthBloc oturumu
  /// kapatır.
  final void Function(String code)? onUnauthorized;

  static const _retried = 'f2f_token_retried';

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await _auth.idToken();
    if (token != null) options.headers['Authorization'] = 'Bearer $token';
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final res = err.response;
    if (res?.statusCode != 401 || err.requestOptions.extra[_retried] == true) {
      if (res?.statusCode == 401) onUnauthorized?.call(_code(res!.data));
      return handler.next(err);
    }
    final code = _code(res!.data);
    // Silinen hesap: yeniden denemenin anlamı yok
    if (code == 'ACCOUNT_DELETED') {
      onUnauthorized?.call(code);
      return handler.next(err);
    }
    try {
      final fresh = await _refresh();
      if (fresh == null) {
        onUnauthorized?.call(code);
        return handler.next(err);
      }
      final retry = err.requestOptions
        ..headers['Authorization'] = 'Bearer $fresh'
        ..extra[_retried] = true;
      return handler.resolve(await _retryDio.fetch<dynamic>(retry));
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        onUnauthorized?.call(_code(e.response!.data));
      }
      return handler.next(e);
    }
  }

  /// Tek uçuşlu yenileme: o anda süren yenileme varsa onu bekler.
  Future<String?> _refresh() =>
      _refreshing ??= _auth.idToken(forceRefresh: true).whenComplete(() {
        _refreshing = null;
      });

  static String _code(Object? body) => body is Map && body['code'] is String
      ? body['code'] as String
      : 'UNAUTHORIZED';
}
