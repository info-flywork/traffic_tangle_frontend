import 'dart:convert';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:traffic_tangle/core/di/injection.dart';
import 'package:traffic_tangle/core/managers/shared_pref_manager.dart';
import 'package:traffic_tangle/data/repository/settings_repository.dart';
import 'package:traffic_tangle/core/theme/app_theme.dart';
import 'package:traffic_tangle/core/utils/app_clock.dart';

/// Figma frame boyutu (mantıksal = fiziksel piksel, DPR 1).
const Size kFigmaFrame = Size(430, 930);

/// Figma'daki sahte status bar yüksekliği + alt home indicator.
const EdgeInsets kFigmaSafeArea = EdgeInsets.only(top: 56, bottom: 34);

/// Golden testleri için gerçek fontları ve `en` çevirilerini yükler.
/// Figma referansları İngilizce olduğundan goldenler `en` ile üretilir.
/// Golden'ların günü: tarih / göreli zaman yazan ekranlar her gün aynı
/// çizilir (`AppClock`; AR-40).
final goldenNow = DateTime(2026, 1, 15, 12);

Future<void> setUpGoldenEnvironment() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  AppClock.now = () => goldenNow;
  final manifest =
      jsonDecode(await rootBundle.loadString('FontManifest.json'))
          as List<dynamic>;
  for (final entry in manifest.cast<Map<String, dynamic>>()) {
    final loader = FontLoader(entry['family'] as String);
    for (final font
        in (entry['fonts'] as List<dynamic>).cast<Map<String, dynamic>>()) {
      loader.addFont(rootBundle.load(font['asset'] as String));
    }
    await loader.load();
  }
  // Emoji: golden ortamında sistem emoji fontu yok — metindeki ☕ / ✨ kutucuk
  // çiziliyordu (UNIO kampüs akışı %71). Noto Color Emoji (OFL) yalnızca testte
  // yüklenir; uygulamaya girmez. Dosya yoksa atlanır.
  final emoji = File('test/golden/support/fonts/NotoColorEmoji.ttf');
  if (emoji.existsSync()) {
    await (FontLoader(
          'NotoColorEmoji',
        )..addFont(Future.value(ByteData.sublistView(emoji.readAsBytesSync()))))
        .load();
  }
  SharedPreferences.setMockInitialValues({});
  // Popup'lardaki ses / müzik / titreşim anahtarları ayar deposunu okur.
  await SharedPrefManager.instance.init();
  if (!getIt.isRegistered<SettingsRepository>()) {
    getIt.registerSingleton(SettingsRepository(SharedPrefManager.instance));
  }
  EasyLocalization.logger.enableBuildModes = [];
  await EasyLocalization.ensureInitialized();
}

/// Çevirileri diskten (asset bundle yerine) okuyan loader: testlerde
/// rootBundle önbellek sorunlarını önler.
class _FileAssetLoader extends AssetLoader {
  const _FileAssetLoader();

  @override
  Future<Map<String, dynamic>> load(String path, Locale locale) async =>
      jsonDecode(
            File('$path/${locale.languageCode}.json').readAsStringSync(),
          )
          as Map<String, dynamic>;
}

/// [child]'ı Figma frame boyutunda çizer, görselleri ve SVG'leri yükler.
Future<void> pumpGolden(
  WidgetTester tester,
  Widget child, {
  Size size = kFigmaFrame,
  EdgeInsets safeArea = kFigmaSafeArea,
  Duration settle = const Duration(milliseconds: 500),
  // Karanlık frame'ler için AppTheme.darkTheme
  // (yalnızca tasarımda karanlık tema varsa üretilir).
  ThemeData? theme,
  // Uzun çeviri taşmalarını yakalamak için her dilde ayrıca çalıştırılır.
  Locale locale = const Locale('en'),
}) async {
  // Safe area view seviyesinde verilir: kök Navigator'da açılan dialog'lar
  // da (showGeneralDialog) aynı MediaQuery'yi görür.
  final padding = FakeViewPadding(
    left: safeArea.left,
    top: safeArea.top,
    right: safeArea.right,
    bottom: safeArea.bottom,
  );
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1
    ..padding = padding
    ..viewPadding = padding;
  addTearDown(tester.view.reset);
  // flutter_test gölgeleri varsayılan olarak kapatır; Figma'daki glow ve
  // gölgeler goldenlerde görünmeli.
  // expectGolden() test bitmeden geri alır (flutter_test invariant'ı).
  debugDisableShadows = false;

  final app = Builder(
    builder: (context) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: _withEmojiFallback(theme ?? AppTheme.lightTheme),
      locale: context.locale,
      supportedLocales: context.supportedLocales,
      localizationsDelegates: context.localizationDelegates,
      home: child,
    ),
  );
  Future<void> mount() async {
    await tester.pumpWidget(
      EasyLocalization(
        supportedLocales: [locale],
        fallbackLocale: locale,
        startLocale: locale,
        path: 'assets/translations',
        assetLoader: const _FileAssetLoader(),
        child: app,
      ),
    );
    // Çeviriler asenkron yüklenir; ekran ağaca girene kadar bekle.
    for (var i = 0; i < 100 && find.byWidget(child).evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump();
    }
    expect(
      find.byWidget(child),
      findsOneWidget,
      reason: 'çeviriler yüklenmedi',
    );
  }

  await mount();
  // Image.file (seçilen fotoğraf) sahte zamanda yüklenmeye başlarsa hiç
  // bitmez — test 2 dk'da zaman aşımına uğrar, golden hiç oluşmaz (UNIO'da 4
  // ekran). Gerçek zamanda yükle, ekranı yeniden kur: önbellekten hazır
  // çizilir.
  final files = {
    for (final e in find.byType(Image).evaluate())
      if ((e.widget as Image).image case final FileImage f) f,
  };
  if (files.isNotEmpty) {
    final context = tester.element(find.byType(MaterialApp));
    for (final f in files) {
      await f.evict();
    }
    await tester.runAsync(() async {
      for (final f in files) {
        await precacheImage(f, context);
      }
    });
    await tester.pumpWidget(const SizedBox());
    await mount();
  }
  await settleImages(tester, settle: settle);
}

/// Ağaçtaki tüm Image/SvgPicture'ları yükler ve pump eder. Dialog veya
/// bottom sheet açtıktan sonra (yeni görseller ağaca girince) tekrar çağır.
Future<void> settleImages(
  WidgetTester tester, {
  Duration settle = const Duration(milliseconds: 500),
}) async {
  for (var pass = 0; pass < 2; pass++) {
    await _loadImages(tester);
    await tester.pump(settle);
  }
}

Future<void> _loadImages(WidgetTester tester) async {
  await tester.runAsync(() async {
    for (final element in find.byType(Image).evaluate()) {
      final image = element.widget as Image;
      // FileImage pumpGolden'da önceden yüklendi; burada beklemek asılı kalır
      if (image.image is FileImage) continue;
      await precacheImage(image.image, element);
    }
    for (final element in find.byType(SvgPicture).evaluate()) {
      final svg = element.widget as SvgPicture;
      await svg.bytesLoader.loadBytes(element);
    }
    await Future<void>.delayed(const Duration(milliseconds: 50));
  });
  await tester.pump();
}

/// Golden'ı alır ve [pumpGolden]'ın açtığı gölgeleri test bitmeden kapatır.
Future<void> expectGolden(Finder finder, String path) async {
  // Ekran hata verdiyse golden alınmaz: --update-goldens hata ekranını
  // (kırmızı zemin, sarı yazı) kaydediyordu ve sonraki koşular onunla
  // "geçiyordu" (UNIO story viewer).
  expect(
    TestWidgetsFlutterBinding.instance.takeException(),
    isNull,
    reason: 'ekran hata verdi — golden hata görüntüsünü kaydetmesin',
  );
  try {
    await expectLater(finder, matchesGoldenFile(path));
  } finally {
    debugDisableShadows = true;
  }
}

/// Figma'da tek sayfaya sığan ekran Figma boyutunda kaydırılmamalı.
/// Golden testte `pumpGolden`'dan sonra çağrılır (frame yüksekliği ≤ cihaz).
void expectFitsOnePage(WidgetTester tester) {
  for (final state in tester.stateList<ScrollableState>(
    find.byType(Scrollable),
  )) {
    final p = state.position;
    if (p.axis != Axis.vertical || !p.hasContentDimensions) continue;
    expect(
      p.maxScrollExtent,
      lessThanOrEqualTo(0.5),
      reason:
          "Figma'da tek sayfaya sığan ekran kayıyor "
          '(${p.maxScrollExtent.toStringAsFixed(0)} px fazla içerik) — '
          'sabit yükseklik/padding yerine Spacer/Expanded, AppFitBody kullan',
    );
  }
}

/// Görünmez konteyner yok: rengi / kenarlığı olan bir kutu tek boyutta 0
/// çizilmişse (ör. `Column` içinde `crossAxisAlignment: stretch` olmadan
/// çocuksuz `ColoredBox`) Figma'daki katman ekranda görünmez. Her golden
/// testinde çağrılır (kullanıcı geri bildirimi 2026-10-14).
void expectNoInvisibleBoxes(WidgetTester tester) {
  final bad = <String>[];
  final boxes = find.byWidgetPredicate((w) {
    if (w is ColoredBox) return w.color.a > 0;
    if (w is DecoratedBox && w.decoration is BoxDecoration) {
      final d = w.decoration as BoxDecoration;
      return d.color != null || d.border != null || d.gradient != null;
    }
    return false;
  });
  for (final e in boxes.evaluate()) {
    final r = e.renderObject;
    if (r is! RenderBox || !r.hasSize) continue;
    // İkisi birden 0 ise bilinçli gizleme; yalnızca biri 0 ise hata
    if ((r.size.width == 0) != (r.size.height == 0)) {
      bad.add(
        '${e.widget.runtimeType} ${r.size} @ ${r.localToGlobal(Offset.zero)}',
      );
    }
  }
  expect(
    bad,
    isEmpty,
    reason:
        'Görünmez konteyner: rengi/kenarlığı var ama genişliği ya da '
        'yüksekliği 0 — Column/Row içinde stretch ya da sabit boyut ver',
  );
}

/// Yazı stilleri font ailesini açıkça verdiği için test ortamı emojiyi başka
/// fonttan aramaz; temaya yedek font eklenir (Material'in DefaultTextStyle'ı
/// üzerinden her Text'e geçer). Gerçek cihazda sistem emoji fontu zaten var.
ThemeData _withEmojiFallback(ThemeData theme) {
  const fallback = ['NotoColorEmoji'];
  return theme.copyWith(
    textTheme: theme.textTheme.apply(fontFamilyFallback: fallback),
    primaryTextTheme: theme.primaryTextTheme.apply(
      fontFamilyFallback: fallback,
    ),
  );
}
