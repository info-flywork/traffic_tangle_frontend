import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:traffic_tangle/core/network/interceptors/timing_interceptor.dart';
import 'package:traffic_tangle/core/network/mock/mock_routes.dart';

/// Front-end modunda tüm istekleri `assets/mock/` JSON'larından cevaplar.
/// Repository + NetworkManager + model kodu gerçek kalır; yalnızca cevap
/// kaynağı sahtedir. Varsayılan gecikme YOK (sahte bekleme yasak); testler
/// `delay` ya da `MOCK_LATENCY_MS` ile ağ gecikmesini taklit edebilir.
class MockInterceptor extends Interceptor {
  MockInterceptor({
    required this.scenario,
    this.delay = Duration.zero,
    AssetBundle? bundle,
  }) : _bundle = bundle ?? rootBundle;

  final String scenario;
  final Duration delay;
  final AssetBundle _bundle;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final startedAt = DateTime.now();
    final watch = Stopwatch()..start();
    // Cevap burada verilir → Dio TimingInterceptor'ın cevap adımını
    // çalıştırmaz; ölçümü kendimiz kaydederiz (ekran başına istek ölçümü mock
    // modda da çalışsın)
    void record(int status) => TimingInterceptor.add(
      ApiTiming(
        method: options.method.toUpperCase(),
        path: options.path,
        status: status,
        duration: watch.elapsed,
        startedAt: startedAt,
      ),
    );
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    final key = '${options.method.toUpperCase()} ${options.path}';
    final file = mockRoutes[key] ?? _match(key);

    if (file == null) {
      record(404);
      return handler.reject(
        DioException(
          requestOptions: options,
          message: 'Mock route not found: $key',
        ),
      );
    }

    if (scenario == 'error') {
      record(200);
      return handler.resolve(
        Response<Map<String, dynamic>>(
          requestOptions: options,
          statusCode: 200,
          data: {'status': 'error', 'message': 'Mock error', 'data': null},
        ),
      );
    }

    final raw = await _load(file);
    record(200);
    handler.resolve(
      Response<Map<String, dynamic>>(
        requestOptions: options,
        statusCode: 200,
        data: jsonDecode(raw) as Map<String, dynamic>,
      ),
    );
  }

  /// `'PATCH /tasks/:id'` gibi parametreli kayıtlar: `:x` tek bir yol
  /// parçasıyla eşleşir.
  static String? _match(String key) {
    final parts = key.split('/');
    for (final entry in mockRoutes.entries) {
      final pattern = entry.key.split('/');
      if (pattern.length != parts.length) continue;
      var ok = true;
      for (var i = 0; i < parts.length && ok; i++) {
        ok = pattern[i].startsWith(':') || pattern[i] == parts[i];
      }
      if (ok) return entry.value;
    }
    return null;
  }

  Future<String> _load(String file) async {
    if (scenario == 'empty') {
      final emptyFile = file.replaceFirst('.json', '.empty.json');
      final manifest = await AssetManifest.loadFromAssetBundle(_bundle);
      if (manifest.listAssets().contains(emptyFile)) {
        return _bundle.loadString(emptyFile);
      }
    }
    return _bundle.loadString(file);
  }
}
