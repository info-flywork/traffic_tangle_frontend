import 'package:dio/dio.dart';
import 'package:traffic_tangle/core/network/network_status.dart';

/// İsteklerin sonucunu [NetworkStatus]'a bildirir: sunucudan gelen her cevap
/// (hata kodu dahil) "internet var"; bağlantı kurulamaması / zaman aşımı "şüphe".
class NetworkStatusInterceptor extends Interceptor {
  NetworkStatusInterceptor(this._status);

  final NetworkStatus _status;

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    _status.reportSuccess();
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (err.response != null) {
      _status.reportSuccess();
    } else if (const {
      DioExceptionType.connectionError,
      DioExceptionType.connectionTimeout,
    }.contains(err.type)) {
      _status.reportFailure();
    }
    handler.next(err);
  }
}
