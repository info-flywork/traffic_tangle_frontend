import 'package:equatable/equatable.dart';

/// Giriş yapmış kullanıcı (Firebase tarafı). Backend'deki kullanıcı kimliği
/// değil — o `SessionManager.backendUserId`.
class AuthUser extends Equatable {
  const AuthUser({
    required this.uid,
    required this.provider,
    this.email,
    this.displayName,
    this.photoUrl,
    this.isAnonymous = false,
  });

  final String uid;
  final String provider;
  final String? email;
  final String? displayName;
  final String? photoUrl;
  final bool isAnonymous;

  @override
  List<Object?> get props => [uid, provider, email, isAnonymous];
}

/// Giriş hatası — `code` makinece okunur, `message` kullanıcıya gösterilebilir
/// anahtar değil; ekran `code`'a göre çeviri anahtarı seçer.
class AuthFailure implements Exception {
  const AuthFailure(this.code, [this.message = '']);

  /// cancelled | network | invalid-credential | user-disabled | email-in-use |
  /// weak-password | invalid-email | invalid-code | too-many-requests |
  /// not-configured | unknown
  final String code;
  final String message;

  bool get isCancelled => code == 'cancelled';

  @override
  String toString() =>
      'AuthFailure($code${message.isEmpty ? '' : ': $message'})';
}

/// Kimlik doğrulama (Firebase Auth). Mock modunda `MockAuthGateway` kullanılır.
abstract class AuthGateway {
  Stream<AuthUser?> authStateChanges();
  AuthUser? get currentUser;

  /// Backend isteklerinin `Authorization: Bearer` token'ı (süresi dolarsa
  /// kendiliğinden yenilenir).
  Future<String?> idToken({bool forceRefresh = false});

  Future<AuthUser> signInWithGoogle();
  Future<AuthUser> signInWithApple();
  Future<AuthUser> signInWithEmail(String email, String password);
  Future<AuthUser> registerWithEmail(String email, String password);
  Future<void> sendPasswordReset(String email);

  /// SMS gönderir → doğrulama kimliği (kod ekranına taşınır).
  Future<String> startPhoneVerification(String phoneE164);
  Future<AuthUser> confirmPhoneCode(String verificationId, String smsCode);
  Future<AuthUser> signInAnonymously();
  Future<void> signOut();
}
