import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:traffic_tangle/core/di/injection.dart';
import 'package:traffic_tangle/core/game/board_geometry.dart';
import 'package:traffic_tangle/core/store/mutation_queue.dart';
import 'package:traffic_tangle/data/model/progress/player_progress.dart';
import 'package:traffic_tangle/data/repository/progress_remote.dart';
import 'package:traffic_tangle/domain/game/game_snapshot.dart';
import 'package:traffic_tangle/domain/game/level.dart';
import 'package:traffic_tangle/main.dart' as app;
import 'package:traffic_tangle/presentation/game/bloc/game_bloc.dart';
import 'package:traffic_tangle/presentation/game/bloc/game_state.dart';
import 'package:traffic_tangle/presentation/game/view/game_view.dart';

/// Uçtan uca testlerin ortak yardımcıları: uygulamanın kendi main'i, gerçek
/// (yerel) backend, gerçek cihaz girişi (AUTH_MODE=device).

/// Temiz kurulum gibi başlatır: yerel ilerleme ve cihaz kimliği silinir →
/// backend'de yeni bir oyuncu (test başına ayrı veri), sonra `app.main()`.
Future<void> launchFreshApp(WidgetTester tester) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.clear();
  await const FlutterSecureStorage().deleteAll();
  await app.main();
  await tester.pump();
}

/// Ağ / animasyon için süreli bekleme (`pumpAndSettle` değil).
Future<void> pumpUntil(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 30),
}) async {
  final end = DateTime.now().add(timeout);
  while (finder.evaluate().isEmpty) {
    if (DateTime.now().isAfter(end)) {
      fail('${timeout.inSeconds} sn içinde bulunamadı: $finder');
    }
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Koşul doğru olana kadar kare ilerletir.
Future<void> pumpUntilTrue(
  WidgetTester tester,
  Future<bool> Function() condition, {
  Duration timeout = const Duration(seconds: 30),
  String reason = 'koşul',
}) async {
  final end = DateTime.now().add(timeout);
  while (!await condition()) {
    if (DateTime.now().isAfter(end)) fail('${timeout.inSeconds} sn: $reason');
    await tester.pump(const Duration(milliseconds: 200));
  }
}

/// Belli bir süre kare ilerletir (animasyonlar için).
Future<void> pumpFor(WidgetTester tester, Duration d) async {
  final end = DateTime.now().add(d);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Finder byText(String localeKey) => find.text(localeKey.tr());

Future<void> tapAndPump(WidgetTester tester, Finder finder) async {
  await pumpUntil(tester, finder);
  await tester.ensureVisible(finder.first);
  await tester.tap(finder.first);
  await pumpFor(tester, const Duration(milliseconds: 400));
}

/// Kuyruktaki değişiklikler gönderilene kadar bekler, sonra ilerlemeyi
/// SUNUCUDAN okur (AR-29: değişiklik sunucuya gerçekten gitti mi).
Future<PlayerProgress> serverProgress(WidgetTester tester) async {
  final queue = getIt<MutationQueue>();
  await pumpUntilTrue(
    tester,
    () async => await queue.watchPending().first == 0,
    reason: 'değişiklik kuyruğu boşalmadı (sunucu reddetti / ağ yok?)',
  );
  // Gönderimin cevabı uygulanırken kısa pay
  await pumpFor(tester, const Duration(milliseconds: 500));
  final p = await getIt<ProgressRemote>().fetchProgress();
  expect(p, isNotNull, reason: 'GET /me/progress boş döndü');
  return p!;
}

// ── Oyun tahtası ──

GameBloc gameBloc(WidgetTester tester) =>
    BlocProvider.of<GameBloc>(tester.element(find.byType(GameView)));

GameReady gameReady(WidgetTester tester) {
  final s = gameBloc(tester).state;
  expect(s, isA<GameReady>(), reason: 'oyun durumu hazır değil: $s');
  return s as GameReady;
}

bool get onGame => find.byType(GameView).evaluate().isNotEmpty;

Future<void> untilGameReady(WidgetTester tester) async {
  final end = DateTime.now().add(const Duration(seconds: 30));
  while (!(onGame && gameBloc(tester).state is GameReady)) {
    if (DateTime.now().isAfter(end)) fail('oyun ekranı 30 sn içinde açılmadı');
    await tester.pump(const Duration(milliseconds: 100));
  }
  await pumpFor(tester, const Duration(milliseconds: 600));
}

// GameBoardArea ölçüleri (widget ile aynı): kenar 20, iç boşluk 12,
// tahta 356, hücre aralığı 4.
const double _margin = 20;
const double _inset = 12;
const double _boardWidth = 356;
const double _panSlop = 36;

/// Aracı kendi ekseninde [cells] hücre sürükler (+ sağ / aşağı). Tahta
/// cihazda ölçeklenebilir (AppFitBody): ölçek, çizilen genişlik / yerleşim
/// genişliğinden hesaplanır.
Future<void> dragCar(WidgetTester tester, int carId, int cells) async {
  if (cells == 0) return;
  final s = gameReady(tester);
  final car = s.snapshot.cars.firstWhere((c) => c.id == carId);
  final geo = BoardGeometry.fit(
    rows: s.snapshot.rows,
    cols: s.snapshot.cols,
    width: _boardWidth - 2 * _inset,
    gap: 4,
  );
  final area = find.byType(GameBoardArea);
  final topLeft = tester.getTopLeft(area);
  final scale =
      (tester.getBottomRight(area).dx - topLeft.dx) /
      tester.getSize(area).width;
  final unit = car.axis == CarAxis.horizontal
      ? const Offset(1, 0)
      : const Offset(0, 1);
  final sign = cells.isNegative ? -1.0 : 1.0;
  final travel =
      (cells.abs() * geo.pitch + geo.pitch * 0.25) * scale + _panSlop;
  final start =
      topLeft +
      (const Offset(_margin + _inset, _margin + _inset) +
              geo.carRect(car).center) *
          scale;
  final gesture = await tester.startGesture(start);
  await tester.pump();
  const step = 8.0;
  for (var moved = 0.0; moved < travel; moved += step) {
    final d = travel - moved < step ? travel - moved : step;
    await gesture.moveBy(unit * (sign * d));
    await tester.pump(const Duration(milliseconds: 16));
  }
  await gesture.up();
  await pumpFor(tester, const Duration(milliseconds: 700));
}

/// Bölümü motorun kendi ipucuyla (coin harcamadan, `findHint` saf) çözer:
/// her adımda önerilen aracı önerilen yöne sürükler. Oyun ekranından
/// çıkılınca (bitti → yönlendirme) durur.
Future<void> solveLevel(WidgetTester tester, {int maxMoves = 60}) async {
  for (var i = 0; i < maxMoves; i++) {
    if (!onGame) return;
    final s = gameBloc(tester).state;
    if (s is! GameReady || s.exit != null) return;
    final hint = s.session.findHint();
    if (hint == null) {
      if (s.snapshot.cars.isEmpty) return;
      fail('çözüm bulunamadı (bölüm ${s.level.number}, $i. hamle)');
    }
    final before = s.snapshot.movesUsed;
    final exited = s.snapshot.carsExited;
    final sign = switch (hint.direction) {
      HintDirection.right || HintDirection.down => 1,
      HintDirection.left || HintDirection.up => -1,
    };
    await dragCar(tester, hint.car, sign * hint.cells);
    if (!onGame) return;
    final after = gameBloc(tester).state;
    if (after is GameReady &&
        after.exit == null &&
        after.snapshot.movesUsed == before &&
        after.snapshot.carsExited == exited) {
      fail('sürükleme uygulanmadı: araç ${hint.car}, ${hint.direction}');
    }
  }
  fail('$maxMoves hamlede bölüm bitmedi');
}
