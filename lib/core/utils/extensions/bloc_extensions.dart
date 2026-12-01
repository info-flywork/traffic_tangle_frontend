import 'package:bloc/bloc.dart';
import 'package:dio/dio.dart';

extension BlocAwaitExtension<E, S> on Bloc<E, S> {
  /// Event'i ekler ve `until` koşulunu sağlayan ilk state'i bekler.
  /// View/mixin'de `.withLoading(context)` ile birlikte kullanılır:
  ///
  /// ```dart
  /// final state = await bloc
  ///     .addAndWait(const XSubmitted(), until: (s) => s is! XInProgress)
  ///     .withLoading(context);
  /// ```
  Future<S> addAndWait(E event, {required bool Function(S state) until}) {
    final future = stream.firstWhere(until);
    add(event);
    return future;
  }
}

/// Ekran kapanınca (bloc kapanınca) süren istekleri iptal eder; arama / filtre
/// gibi "yenisi eskisini geçersiz kılar" durumlarda [renewRequestToken].
/// Repository metodu `CancelToken? cancelToken` alır ve `NetworkManager`'a
/// geçirir; iptal `RequestCancelledException` olarak gelir — kullanıcıya hata
/// gösterilmez. Önbellekte paylaşılan okumalara (QueryCache) token VERİLMEZ:
/// başka ekran aynı cevabı bekliyor olabilir.
///
/// ```dart
/// class SearchBloc extends Bloc<SearchEvent, SearchState>
///     with RequestScope<SearchEvent, SearchState> { … }
/// await _repo.search(q, cancelToken: renewRequestToken());
/// ```
mixin RequestScope<E, S> on Bloc<E, S> {
  CancelToken _requestToken = CancelToken();

  /// Bu bloc'un isteklerinin ortak iptal anahtarı.
  CancelToken get requestToken => _requestToken;

  /// Öncekini iptal eder, yeni anahtar döner.
  CancelToken renewRequestToken() {
    _requestToken.cancel();
    return _requestToken = CancelToken();
  }

  @override
  Future<void> close() {
    _requestToken.cancel();
    return super.close();
  }
}
