import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:traffic_tangle/core/auth/auth_gateway.dart';

/// Cihaz girişi (oyunlar — Eggbrella / Woodbloom kalıbı): oyuncu hiçbir şey
/// girmez. İlk açılışta rastgele bir cihaz kimliği üretilir (güvenli depoda
/// kalır), `POST /auth/device` ile backend'den erişim + refresh token alınır.
/// Aynı cihaz her zaman aynı hesaba döner. Firebase yok.
///
/// - `idToken()`: erişim token'ı; süresi dolmak üzereyse `POST /auth/refresh`
///   (rotasyon). Refresh geçersizse aynı cihazla yeniden giriş.
/// - Ağ yoksa eski token döner: istek gider, gerekirse interceptor yeniden
///   dener. Oyun yerel-önce çalışır, giriş oyunu bekletmez.
/// - `signOut()` token'ları siler, cihaz kimliğini SİLMEZ (tekrar girişte aynı
///   hesap).
class DeviceAuthGateway implements AuthGateway {
  /// [dio]: token interceptor'ı OLMAYAN istemci (taban adres = API) — yoksa
  /// yenileme kendi kendini çağırır.
  DeviceAuthGateway(
    this._dio, {
    FlutterSecureStorage? storage,
    DateTime Function()? now,
  }) : _storage = storage ?? const FlutterSecureStorage(),
       _now = now ?? DateTime.now {
    final c = _cache;
    if (c != null) {
      _access = c.access;
      _refresh = c.refresh;
      if (c.uid != null) _user = _authUser(c.uid!);
    }
  }

  final Dio _dio;
  final FlutterSecureStorage _storage;
  final DateTime Function() _now;
  final _controller = StreamController<AuthUser?>.broadcast();
  AuthUser? _user;
  String? _access;
  String? _refresh;
  Future<String?>? _renewing;

  static const _deviceKey = 'f2f_device_id';
  static const _accessKey = 'f2f_device_access';
  static const _refreshKey = 'f2f_device_refresh';
  static const _uidKey = 'f2f_device_uid';

  static ({String? access, String? refresh, String? uid})? _cache;

  /// `runApp`'tan önce (Integrations.initialize): kayıtlı oturum okunur ki
  /// `currentUser` ilk karede doğru olsun (SessionManager.restore).
  static Future<void> preload({
    FlutterSecureStorage storage = const FlutterSecureStorage(),
  }) async {
    try {
      _cache = (
        access: await storage.read(key: _accessKey),
        refresh: await storage.read(key: _refreshKey),
        uid: await storage.read(key: _uidKey),
      );
    } on Object catch (e) {
      debugPrint('cihaz oturumu okunamadı: $e');
      _cache = null;
    }
  }

  /// Testler: önceki testin önbelleği kalmasın.
  @visibleForTesting
  static void resetCache() => _cache = null;

  static AuthUser _authUser(String uid) =>
      AuthUser(uid: uid, provider: 'device', isAnonymous: true);

  @override
  Stream<AuthUser?> authStateChanges() async* {
    yield _user;
    yield* _controller.stream;
  }

  @override
  AuthUser? get currentUser => _user;

  @override
  Future<String?> idToken({bool forceRefresh = false}) async {
    if (_user == null) return null;
    if (!forceRefresh && _fresh(_access)) return _access;
    try {
      return await (_renewing ??= _renew().whenComplete(
        () => _renewing = null,
      ));
    } on DioException catch (e) {
      // Ağ yok: eski token'la dene (çevrimdışı oyun bozulmaz)
      if (e.response == null) return _access;
      rethrow;
    }
  }

  @override
  Future<AuthUser> signInAnonymously() async {
    if (_user != null && _refresh != null) return _user!;
    return _login();
  }

  @override
  Future<void> signOut() async {
    _user = null;
    _access = null;
    _refresh = null;
    _cache = null;
    for (final k in [_accessKey, _refreshKey, _uidKey]) {
      await _storage.delete(key: k);
    }
    _controller.add(null);
  }

  // ── Cihaz girişinde olmayan yöntemler ──
  static const _notConfigured = AuthFailure(
    'not-configured',
    'cihaz girişi',
  );

  @override
  Future<AuthUser> signInWithGoogle() async => throw _notConfigured;
  @override
  Future<AuthUser> signInWithApple() async => throw _notConfigured;
  @override
  Future<AuthUser> signInWithEmail(String email, String password) async =>
      throw _notConfigured;
  @override
  Future<AuthUser> registerWithEmail(String email, String password) async =>
      throw _notConfigured;
  @override
  Future<void> sendPasswordReset(String email) async => throw _notConfigured;
  @override
  Future<String> startPhoneVerification(String phoneE164) async =>
      throw _notConfigured;
  @override
  Future<AuthUser> confirmPhoneCode(String verificationId, String smsCode) =>
      throw _notConfigured;

  // ── iç ──

  Future<AuthUser> _login() async {
    final Map<String, dynamic> d;
    try {
      d = _data(
        await _dio.post<Map<String, dynamic>>(
          '/auth/device',
          data: {
            'device_id': await _deviceId(),
            if (_platform != null) 'platform': _platform,
          },
        ),
      );
    } on DioException catch (e) {
      throw AuthFailure(switch (e.response?.statusCode) {
        null => 'network',
        429 => 'too-many-requests',
        401 => 'user-disabled',
        _ => 'unknown',
      }, e.message ?? '');
    }
    final user = d['user'];
    final uid = user is Map ? '${user['id']}' : '';
    if (uid.isEmpty) throw const AuthFailure('unknown', 'kullanıcı yok');
    await _save(d);
    await _storage.write(key: _uidKey, value: uid);
    _user = _authUser(uid);
    _controller.add(_user);
    return _user!;
  }

  Future<String?> _renew() async {
    if (_refresh != null) {
      try {
        await _save(
          _data(
            await _dio.post<Map<String, dynamic>>(
              '/auth/refresh',
              data: {'refresh_token': _refresh},
            ),
          ),
        );
        return _access;
      } on DioException catch (e) {
        if (e.response?.statusCode != 401) rethrow;
      }
    }
    // Refresh geçersiz / yok → aynı cihazla yeniden giriş (aynı hesap)
    try {
      await _login();
    } on AuthFailure {
      return null; // interceptor oturumu kapatır
    }
    return _access;
  }

  Future<void> _save(Map<String, dynamic> d) async {
    final access = d['access_token'];
    final refresh = d['refresh_token'];
    if (access is! String || refresh is! String) {
      throw const AuthFailure('unknown', 'token yok');
    }
    _access = access;
    _refresh = refresh;
    await _storage.write(key: _accessKey, value: access);
    await _storage.write(key: _refreshKey, value: refresh);
  }

  Future<String> _deviceId() async {
    final saved = await _storage.read(key: _deviceKey);
    if (saved != null && saved.length >= 16) return saved;
    final r = Random.secure();
    final id = base64Url
        .encode(List<int>.generate(32, (_) => r.nextInt(256)))
        .replaceAll('=', '');
    await _storage.write(key: _deviceKey, value: id);
    return id;
  }

  /// Süresi 30 sn'den fazla olan token taze sayılır (JWT `exp`).
  bool _fresh(String? token) {
    final exp = _expOf(token);
    return exp != null && exp.isAfter(_now().add(const Duration(seconds: 30)));
  }

  static DateTime? _expOf(String? token) {
    final parts = token?.split('.');
    if (parts == null || parts.length != 3) return null;
    try {
      final payload =
          jsonDecode(
                utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
              )
              as Map<String, dynamic>;
      final exp = payload['exp'];
      return exp is num
          ? DateTime.fromMillisecondsSinceEpoch((exp * 1000).toInt())
          : null;
    } on Object {
      return null;
    }
  }

  static Map<String, dynamic> _data(Response<Map<String, dynamic>> r) {
    final d = r.data?['data'];
    if (d is! Map<String, dynamic>) {
      throw const AuthFailure('unknown', 'boş yanıt');
    }
    return d;
  }

  static String? get _platform => switch (defaultTargetPlatform) {
    TargetPlatform.iOS => 'ios',
    TargetPlatform.android => 'android',
    _ => null,
  };
}
