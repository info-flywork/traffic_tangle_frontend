import 'dart:async';

import 'package:traffic_tangle/core/auth/auth_gateway.dart';

/// Mock modu (USE_MOCK=true — testler, golden, önizleme): Firebase'e gitmeden
/// anında giriş yapar.
class MockAuthGateway implements AuthGateway {
  MockAuthGateway({AuthUser? initialUser}) : _user = initialUser;

  AuthUser? _user;
  final _controller = StreamController<AuthUser?>.broadcast();

  AuthUser _signIn(String provider, {String? email}) {
    _user = AuthUser(
      uid: 'mock-$provider',
      provider: provider,
      email: email ?? 'demo@example.com',
      displayName: 'Demo',
      isAnonymous: provider == 'anonymous',
    );
    _controller.add(_user);
    return _user!;
  }

  @override
  Stream<AuthUser?> authStateChanges() async* {
    yield _user;
    yield* _controller.stream;
  }

  @override
  AuthUser? get currentUser => _user;

  @override
  Future<String?> idToken({bool forceRefresh = false}) async =>
      _user == null ? null : 'mock-token';

  @override
  Future<AuthUser> signInWithGoogle() async => _signIn('google');

  @override
  Future<AuthUser> signInWithApple() async => _signIn('apple');

  @override
  Future<AuthUser> signInWithEmail(String email, String password) async =>
      _signIn('email', email: email);

  @override
  Future<AuthUser> registerWithEmail(String email, String password) async =>
      _signIn('email', email: email);

  @override
  Future<void> sendPasswordReset(String email) async {}

  @override
  Future<String> startPhoneVerification(String phoneE164) async =>
      'mock-verification';

  @override
  Future<AuthUser> confirmPhoneCode(
    String verificationId,
    String smsCode,
  ) async {
    if (smsCode.length != 6) throw const AuthFailure('invalid-code');
    return _signIn('phone');
  }

  @override
  Future<AuthUser> signInAnonymously() async => _signIn('anonymous');

  @override
  Future<void> signOut() async {
    _user = null;
    _controller.add(null);
  }
}
