/// Dış servislerin istemci tarafı ayarları. Bunlar SIR DEĞİLDİR (uygulamaya
/// gömülen herkese açık anahtarlar); gizli anahtarlar yalnızca backend'in
/// .env'inde durur. Değerler kurulumda yazılır; derlemede
/// `--dart-define` ile değiştirilebilir. Boşsa ilgili servis devre dışı kalır
/// (uygulama çökmez).
abstract final class IntegrationConfig {
  /// RevenueCat → Project → API keys → Apple App Store (appl_…)
  static const String revenueCatAppleKey = String.fromEnvironment(
    'RC_APPLE_KEY',
    defaultValue: 'appl_kklavELUkgpWvGZHdRgXlRzpFKr',
  );

  /// RevenueCat → Project → API keys → Google Play (goog_…)
  static const String revenueCatGoogleKey = String.fromEnvironment(
    'RC_GOOGLE_KEY',
    defaultValue: 'goog_hQiUxjezrCTJGSlVxQqSmLVhXfQ',
  );

  /// RevenueCat entitlement kimliği (backend ile aynı)
  static const String premiumEntitlement = 'premium';

  /// OneSignal → Settings → Keys & IDs → App ID
  static const String oneSignalAppId = String.fromEnvironment(
    'ONESIGNAL_APP_ID',
  );

  /// Google ile giriş: Firebase'deki "Web client" OAuth istemci kimliği
  /// (Android'de gerekli)
  static const String googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
  );

  static bool _set(String v) => v.isNotEmpty && !v.startsWith('__');

  static bool get hasRevenueCat =>
      _set(revenueCatAppleKey) || _set(revenueCatGoogleKey);
  static bool get hasOneSignal => _set(oneSignalAppId);
  static String? get googleClient =>
      _set(googleServerClientId) ? googleServerClientId : null;
}
