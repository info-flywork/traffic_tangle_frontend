import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:traffic_tangle/data/model/token/token.dart';
import 'package:traffic_tangle/data/model/user/user.dart';

/// JWT access/refresh token + user JSON -> FlutterSecureStorage.
/// Access token bellekte de tutulur: her istekte anahtarlıktan okumak (platform
/// kanalı) istekleri yavaşlatır; kalıcı kopya yine güvenli depoda.
class AuthCacheManager {
  AuthCacheManager(this._storage);

  final FlutterSecureStorage _storage;
  String? _accessToken;
  bool _accessLoaded = false;

  static const _accessTokenKey = 'access_token';
  static const _refreshTokenKey = 'refresh_token';
  static const _userKey = 'user_json';

  Future<void> saveToken(Token token) async {
    _accessToken = token.accessToken;
    _accessLoaded = true;
    await _storage.write(key: _accessTokenKey, value: token.accessToken);
    await _storage.write(key: _refreshTokenKey, value: token.refreshToken);
  }

  Future<String?> getAccessToken() async {
    if (_accessLoaded) return _accessToken;
    _accessToken = await _storage.read(key: _accessTokenKey);
    _accessLoaded = true;
    return _accessToken;
  }

  Future<String?> getRefreshToken() => _storage.read(key: _refreshTokenKey);

  Future<void> saveUser(User user) =>
      _storage.write(key: _userKey, value: jsonEncode(user.toJson()));

  Future<User?> getUser() async {
    final raw = await _storage.read(key: _userKey);
    if (raw == null) return null;
    return User.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> clearAll() {
    _accessToken = null;
    _accessLoaded = true;
    return _storage.deleteAll();
  }
}
