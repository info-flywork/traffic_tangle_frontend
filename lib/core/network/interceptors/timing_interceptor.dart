import 'dart:collection';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// Tek isteğin ölçümü: yol, durum, toplam süre, boyut ve sunucunun
/// `Server-Timing` başlığı (ör. `db;dur=12, q;desc=3`).
@immutable
class ApiTiming {
  const ApiTiming({
    required this.method,
    required this.path,
    required this.status,
    required this.duration,
    required this.startedAt,
    this.bytes,
    this.serverTiming,
  });

  /// İsteğin başladığı an — ekran açılışında istekler paralel mi, zincir mi
  /// (bir istek öncekiler bitince başlıyorsa yeni tur) buradan çıkar.
  final DateTime startedAt;
  final String method;
  final String path;
  final int? status;
  final Duration duration;
  final int? bytes;
  final String? serverTiming;

  @override
  String toString() =>
      '$method $path ${status ?? '-'} · ${duration.inMilliseconds} ms'
      '${bytes == null ? '' : ' · ${(bytes! / 1024).toStringAsFixed(1)} KB'}'
      '${serverTiming == null ? '' : ' · sunucu $serverTiming'}';
}

/// Her isteğin süresini ölçer (skill: flutter-data-layer). Debug'da konsola
/// `[api] GET /cvs 200 · 231 ms · 4.1 KB · sunucu db;dur=12` yazar; son 200
/// ölçüm [recent]'te durur — testler ekran başına istek sayısını ve sırasını
/// buradan okur. Yavaş uç hangisi, sorusunun cevabı.
class TimingInterceptor extends Interceptor {
  TimingInterceptor({this.log = kDebugMode});

  final bool log;

  static const _startKey = 'f2f_timing_start';
  static const _max = 200;
  static final Queue<ApiTiming> _recent = Queue<ApiTiming>();

  /// En eski → en yeni.
  static List<ApiTiming> get recent => List.unmodifiable(_recent);

  static void clear() => _recent.clear();

  static const _atKey = 'f2f_timing_at';

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.extra[_startKey] = Stopwatch()..start();
    options.extra[_atKey] = DateTime.now();
    handler.next(options);
  }

  /// Açılıştaki istek turu sayısı: aynı anda başlayanlar tek tur; biri
  /// öncekiler bittikten sonra başlıyorsa (zincir / şelale) yeni tur.
  static int rounds(Iterable<ApiTiming> timings) {
    final list = timings.toList()
      ..sort((a, b) => a.startedAt.compareTo(b.startedAt));
    var rounds = 0;
    DateTime? roundEnd;
    for (final t in list) {
      final end = t.startedAt.add(t.duration);
      if (roundEnd == null || !t.startedAt.isBefore(roundEnd)) {
        rounds++;
        roundEnd = end;
      } else if (end.isAfter(roundEnd)) {
        roundEnd = end;
      }
    }
    return rounds;
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    _record(response.requestOptions, response);
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    _record(err.requestOptions, err.response);
    handler.next(err);
  }

  void _record(RequestOptions options, Response<dynamic>? response) {
    final watch = options.extra.remove(_startKey);
    final at = options.extra.remove(_atKey);
    if (watch is! Stopwatch) return;
    final length = response?.headers.value(Headers.contentLengthHeader);
    final timing = ApiTiming(
      method: options.method.toUpperCase(),
      path: options.path,
      status: response?.statusCode,
      duration: watch.elapsed,
      startedAt: at is DateTime ? at : DateTime.now().subtract(watch.elapsed),
      bytes: length == null ? null : int.tryParse(length),
      serverTiming: response?.headers.value('server-timing'),
    );
    add(timing, log: log);
  }

  /// Ölçümü kaydet. Cevabı istek aşamasında kendisi veren interceptor'lar
  /// (MockInterceptor: Dio o durumda diğer interceptor'ların cevap adımını
  /// çalıştırmaz) bunu doğrudan çağırır.
  static void add(ApiTiming timing, {bool log = kDebugMode}) {
    _recent.addLast(timing);
    while (_recent.length > _max) {
      _recent.removeFirst();
    }
    if (log) debugPrint('[api] $timing');
  }
}
