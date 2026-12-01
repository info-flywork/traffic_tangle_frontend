class NetworkException implements Exception {
  const NetworkException(this.message, {this.statusCode});

  factory NetworkException.emptyResponse() =>
      const NetworkException('Empty response');

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

/// İstek bilerek iptal edildi (ekran kapandı / yerine yenisi gönderildi) —
/// hata değildir; bloc'lar bunu kullanıcıya göstermez.
class RequestCancelledException extends NetworkException {
  const RequestCancelledException() : super('Request cancelled');
}
