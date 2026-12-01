import 'package:traffic_tangle/core/sound/sound_manager.dart';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:traffic_tangle/core/store/app_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:traffic_tangle/app.dart';
import 'package:traffic_tangle/core/di/injection.dart';
import 'package:traffic_tangle/core/managers/shared_pref_manager.dart';
import 'package:traffic_tangle/core/router/app_router.dart';

/// Akış testleri (G6) için uygulamayı gerçek router, DI, MockInterceptor ve
/// çevirilerle başlatır. `appRouter` global olduğundan **her akış ayrı test
/// dosyasında** olmalı (flutter test her dosyayı ayrı izolatta çalıştırır).
///
/// ```dart
/// @Tags(['flow'])
/// library;
///
/// void main() {
///   setUp(() => setUpFlowEnvironment(prefs: {'tutorial_seen': true}));
///   testWidgets('home → shop → geri', (tester) async {
///     await pumpApp(tester);
///     await tapKey(tester, 'home.shop');
///     expect(find.byType(ShopView), findsOneWidget);
///   });
/// }
/// ```
Future<void> setUpFlowEnvironment({
  Map<String, Object> prefs = const {},
  Map<String, String> secure = const {},
}) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Kopya: eklentiler mock haritaya yazar (const harita değiştirilemez)
  SharedPreferences.setMockInitialValues({...prefs});
  FlutterSecureStorage.setMockInitialValues({...secure});
  EasyLocalization.logger.enableBuildModes = [];
  await EasyLocalization.ensureInitialized();
  await SharedPrefManager.instance.init();
  await getIt.reset();
  configureDependencies();
  // Testte dosya sistemi yok: drift veritabanı bellekte açılır.
  getIt
    ..allowReassignment = true
    ..registerLazySingleton<AppDatabase>(
      () => AppDatabase(
        DatabaseConnection(
          NativeDatabase.memory(),
          closeStreamsSynchronously: true,
        ),
      ),
    )
    // Testte ses eklentisi yok: dosya yüklemeyen sessiz ses yöneticisi.
    ..registerLazySingleton<SoundManager>(_SilentSound.new)
    ..allowReassignment = false;
}

/// Uygulamayı açar; [location] verilirse oraya gider (yoksa initial route).
Future<void> pumpApp(
  WidgetTester tester, {
  String? location,
  Size size = const Size(430, 930),
  Locale locale = const Locale('en'),
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  if (location != null) appRouter.go(location);
  await tester.pumpWidget(
    EasyLocalization(
      supportedLocales: [locale],
      fallbackLocale: locale,
      startLocale: locale,
      path: 'assets/translations',
      assetLoader: const _FileAssetLoader(),
      child: const App(),
    ),
  );
  // Çeviriler asenkron yüklenir; Router ağaca girene kadar bekle.
  for (
    var i = 0;
    i < 100 && find.byType(Router<Object>).evaluate().isEmpty;
    i++
  ) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump();
  }
  await settle(tester);
}

/// Sonsuz animasyonlarda takılmayan pumpAndSettle: en fazla [maxFrames] kare.
/// Mock gecikmeleri ve sayfa geçişleri için yeterli süre ilerletir.
Future<void> settle(
  WidgetTester tester, {
  Duration step = const Duration(milliseconds: 100),
  int maxFrames = 40,
}) async {
  for (var i = 0; i < maxFrames; i++) {
    await tester.pump(step);
    if (!tester.binding.hasScheduledFrame) break;
  }
}

/// Çeviri anahtarıyla görünen metne dokunur (ör. 'home.shop').
Future<void> tapKey(WidgetTester tester, String key) async {
  final finder = find.text(key.tr());
  expect(finder, findsWidgets, reason: 'ekranda "$key" metni yok');
  await tester.tap(finder.first, warnIfMissed: false);
  await settle(tester);
}

/// Semantics etiketiyle (yalnız ikonlu butonlar) dokunur.
Future<void> tapLabel(WidgetTester tester, String label) async {
  final finder = find.bySemanticsLabel(label);
  expect(finder, findsWidgets, reason: 'ekranda "$label" etiketli öğe yok');
  await tester.tap(finder.first, warnIfMissed: false);
  await settle(tester);
}

/// Geri (AppBar geri / sistem geri) — `Navigator.maybePop`.
Future<void> goBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await settle(tester);
}

class _FileAssetLoader extends AssetLoader {
  const _FileAssetLoader();

  @override
  Future<Map<String, dynamic>> load(String path, Locale locale) async =>
      jsonDecode(
            File('$path/${locale.languageCode}.json').readAsStringSync(),
          )
          as Map<String, dynamic>;
}

class _SilentSound extends SoundManager {
  @override
  Future<void> preload() async {}
}
