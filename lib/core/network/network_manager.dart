import 'dart:math';

import 'package:dio/dio.dart';
import 'package:traffic_tangle/core/base/model/base_model.dart';
import 'package:traffic_tangle/core/base/model/base_response.dart';
import 'package:traffic_tangle/core/network/network_exception.dart';
import 'package:traffic_tangle/core/utils/enum/request_type.dart';

class NetworkManager {
  NetworkManager(this._dio);

  final Dio _dio;

  Future<T?> send<T extends BaseModel<T>>({
    required String path,
    required RequestType method,
    required T Function(Map<String, dynamic> json) parserModel,
    Map<String, dynamic>? data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
    String? idempotencyKey,
  }) async {
    try {
      final response = await _dio.request<Map<String, dynamic>>(
        path,
        data: data,
        queryParameters: queryParameters,
        cancelToken: cancelToken,
        options: _options(method, idempotencyKey),
      );
      final body = response.data;
      if (body == null) return null;
      final baseResponse = BaseResponse<T>.fromJson(body, parserModel);
      if (!baseResponse.isSuccess) {
        throw NetworkException(
          baseResponse.message ?? 'Request failed',
          statusCode: response.statusCode,
        );
      }
      return baseResponse.data;
    } on DioException catch (e) {
      throw _failure(e);
    }
  }

  /// Gövdesi olmayan cevaplar için (AR-29: değiştir / sil / beğen / gönder).
  /// Mock modunda `assets/mock/ok.json` yeterli.
  Future<void> sendVoid({
    required String path,
    required RequestType method,
    Map<String, dynamic>? data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
    String? idempotencyKey,
  }) async {
    try {
      final response = await _dio.request<Map<String, dynamic>>(
        path,
        data: data,
        queryParameters: queryParameters,
        cancelToken: cancelToken,
        options: _options(method, idempotencyKey),
      );
      final body = response.data;
      if (body != null && body['status'] == 'error') {
        throw NetworkException(
          body['message'] as String? ?? 'Request failed',
          statusCode: response.statusCode,
        );
      }
    } on DioException catch (e) {
      throw _failure(e);
    }
  }

  /// Bekleyen değişiklik kuyruğu için (MutationQueue): cevabın ham `data`'sı.
  Future<Object?> sendRaw({
    required String path,
    required RequestType method,
    Map<String, dynamic>? data,
    String? idempotencyKey,
  }) async {
    try {
      final response = await _dio.request<Map<String, dynamic>>(
        path,
        data: data,
        options: _options(method, idempotencyKey),
      );
      final body = response.data;
      if (body != null && body['status'] == 'error') {
        throw NetworkException(
          body['message'] as String? ?? 'Request failed',
          statusCode: response.statusCode,
        );
      }
      return body?['data'];
    } on DioException catch (e) {
      throw _failure(e);
    }
  }

  /// Dosya yükleme (multipart, skill: media-pipeline): `onProgress` 0..1 —
  /// buton içinde yüzde gösterilir. Yükleme için zaman aşımı uzun (60 sn).
  Future<T> upload<T extends BaseModel<T>>({
    required String path,
    required String filePath,
    required T Function(Map<String, dynamic> json) parserModel,
    Map<String, String> fields = const {},
    void Function(double progress)? onProgress,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        path,
        data: FormData.fromMap({
          ...fields,
          'file': await MultipartFile.fromFile(filePath),
        }),
        cancelToken: cancelToken,
        options: Options(
          sendTimeout: const Duration(seconds: 60),
          receiveTimeout: const Duration(seconds: 60),
        ),
        onSendProgress: onProgress == null
            ? null
            : (sent, total) {
                if (total > 0) onProgress(sent / total);
              },
      );
      final body = response.data;
      if (body == null) throw NetworkException.emptyResponse();
      final base = BaseResponse<T>.fromJson(body, parserModel);
      final data = base.data;
      if (!base.isSuccess || data == null) {
        throw NetworkException(
          base.message ?? 'Upload failed',
          statusCode: response.statusCode,
        );
      }
      return data;
    } on DioException catch (e) {
      throw _failure(e);
    }
  }

  /// Değişiklik isteklerine `Idempotency-Key` (skill mobile-api-contract):
  /// backend aynı anahtarı ikinci kez görürse işi yeniden yapmaz, ilk yanıtı
  /// döner. Bu sayede zayıf ağda yazma istekleri de güvenle yeniden denenir
  /// (RetryInterceptor) ve çevrimdışı kuyruk tekrar gönderebilir. Aynı
  /// mantıksal işi tekrar gönderen çağıran (kuyruk) kendi anahtarını verir.
  Options _options(RequestType method, String? idempotencyKey) {
    final write = method != RequestType.get;
    return Options(
      method: method.value,
      headers: write
          ? {'Idempotency-Key': idempotencyKey ?? newIdempotencyKey()}
          : null,
    );
  }

  static final _random = Random.secure();

  /// 128 bit rastgele, onaltılık.
  static String newIdempotencyKey() => List.generate(
    16,
    (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();

  NetworkException _failure(DioException e) {
    if (CancelToken.isCancel(e)) return const RequestCancelledException();
    final body = e.response?.data;
    final message = body is Map<String, dynamic>
        ? body['message'] as String?
        : null;
    return NetworkException(
      message ?? e.message ?? 'Network error',
      statusCode: e.response?.statusCode,
    );
  }
}
