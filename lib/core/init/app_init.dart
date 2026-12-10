import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:traffic_tangle/core/cache/query_cache.dart';
import 'package:traffic_tangle/core/cache/shared_pref_query_store.dart';
import 'package:traffic_tangle/core/init/app_orientation.dart';
import 'package:traffic_tangle/core/managers/shared_pref_manager.dart';

/// Uygulama başlangıç sırası.
abstract final class AppInit {
  static const List<Locale> supportedLocales = [Locale('en')];
  static const Locale fallbackLocale = Locale('en');
  static const String translationsPath = 'assets/translations';

  /// İlk kareden önce yalnızca zorunlular — paralel (flutter-startup).
  static Future<void> initialize() async {
    WidgetsFlutterBinding.ensureInitialized();
    // RESET_DEVICE: yalnız test (--dart-define) — kayıtlı cihaz kimliğini ve
    // token'ları siler; sunucu yeni oyuncu açar (ilk kez oynuyormuş gibi).
    if (const bool.fromEnvironment('RESET_DEVICE')) {
      await const FlutterSecureStorage().deleteAll();
    }
    await Future.wait([
      SystemChrome.setPreferredOrientations(AppOrientation.preferred),
      EasyLocalization.ensureInitialized(),
      SharedPrefManager.instance.init(),
    ]);
    // Kalıcı önbellek: ana ekranlar son veriyle anında açılır
    // (skill: flutter-data-layer)
    QueryCache.instance.attach(
      SharedPrefQueryStore(SharedPrefManager.instance.prefs),
    );
  }
}
