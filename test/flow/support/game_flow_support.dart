import 'package:traffic_tangle/presentation/game/bloc/game_event.dart';
import 'package:traffic_tangle/domain/game/snake_route.dart';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traffic_tangle/core/game/board_geometry.dart';
import 'package:traffic_tangle/core/router/app_router.dart';
import 'package:traffic_tangle/core/router/route_paths.dart';
import 'package:traffic_tangle/data/model/progress/player_progress.dart';
import 'package:traffic_tangle/data/model/progress/saved_game.dart';
import 'package:traffic_tangle/data/repository/level_repository.dart';
import 'package:traffic_tangle/data/repository/progress_repository.dart';
import 'package:traffic_tangle/domain/game/game_session.dart';
import 'package:traffic_tangle/domain/game/game_snapshot.dart';
import 'package:traffic_tangle/domain/game/level.dart';
import 'package:traffic_tangle/presentation/game/bloc/game_bloc.dart';
import 'package:traffic_tangle/presentation/game/bloc/game_state.dart';
import 'package:traffic_tangle/presentation/game/game_args.dart';
import 'package:traffic_tangle/presentation/game/view/game_view.dart';

import 'flow_harness.dart';

/// Oyun akışları için yardımcılar. Tahta ölçüsü `GameBoardArea` ile aynıdır
/// (_boardWidth 356 − 2 × _inset 12, boşluk 4): hücre adımı (pitch) buradan
/// hesaplanır, sürükleme mesafesi hücre sayısına göre verilir.
const double _boardInnerWidth = 356 - 2 * 12;
const double _boardGap = 4;

/// Ortam: flow_harness + bağlantı (connectivity_plus) kanalı mock'u. Eklenti
/// test ortamında yok; kanal yanıtsız kalırsa uygulama `MissingPluginException`
/// fırlatır. Yalnızca dinleme / iptal yanıtlanır, olay gönderilmez (çevrimiçi).
Future<void> setUpGameFlow({Map<String, Object> prefs = const {}}) async {
  await setUpFlowEnvironment(prefs: prefs);
  await _loadAppFonts();
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMessageHandler(
        'dev.fluttercommunity.plus/connectivity_status',
        (_) async => const StandardMethodCodec().encodeSuccessEnvelope(null),
      );
}

/// Gerçek yazı tipleri (golden ile aynı): test varsayılan fontu metin
/// ölçülerini değiştirir ve sahte taşmalar üretir.
Future<void> _loadAppFonts() async {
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
}

/// Oyunu doğrudan [args] ile açar (splash'i atlar; `extra:` yalnızca router'dan
/// geçer). Uygulama splash'ten geçmediği için yönlendirme testi değildir.
Future<void> pumpGameWith(WidgetTester tester, GameArgs? args) async {
  appRouter.go(RoutePaths.game.path, extra: args);
  await pumpApp(tester, size: kGameFrame);
}

/// Oyun karelerinin boyutu (golden'lar ile aynı: 430 × 1044). 930 yükseklikte
/// iskelet 6 px taşıyor (game_skeleton_body.dart).
const Size kGameFrame = Size(430, 1044);

/// `player_progress` tercihi: öğretici durumu ve açık bölüm.
Map<String, Object> progressPrefs({
  bool tutorialSeen = true,
  int highestUnlockedLevel = 1,
}) => {
  ProgressRepository.progressKey: jsonEncode(
    PlayerProgress(
      tutorialSeen: tutorialSeen,
      highestUnlockedLevel: highestUnlockedLevel,
    ).toJson(),
  ),
};

/// Bölüm [level] için iki hamlelik yarım kayıt (gerçek bölüm verisinden,
/// motorun kendi toJson'u ile). Dosya okuması gerçek zaman ister.
Future<SavedGame> midGameSave(WidgetTester tester, {int level = 1}) async {
  final def = (await tester.runAsync(
    () => LevelRepository(
      loadAsset: (p) => File(p).readAsString(),
    ).getLevel(level),
  ))!;
  final session = GameSession(def);
  var moved = 0;
  for (final car in def.cars) {
    if (moved >= 2) break;
    final steps = session.snakeStepsOf(car.id, fromTail: false);
    if (steps.isEmpty) continue;
    if (!session.playSnakeStep(car.id, steps.first, fromTail: false).rejected) {
      moved++;
    }
  }
  return SavedGame(
    levelNumber: level,
    board: session.toJson(),
    savedAt: DateTime(2026, 1, 15, 12),
    movesUsed: session.movesUsed,
    carsExited: session.carsExited,
  );
}

/// Ana ekrandan (bölüm seçimi) başlar.
Future<void> pumpCity(WidgetTester tester) => pumpApp(
  tester,
  location: RoutePaths.sectionSelect.path,
);

GameBloc gameBloc(WidgetTester tester) =>
    BlocProvider.of<GameBloc>(tester.element(find.byType(GameView)));

GameReady gameReady(WidgetTester tester) {
  final s = gameBloc(tester).state;
  expect(s, isA<GameReady>(), reason: 'oyun durumu hazır değil: $s');
  return s as GameReady;
}

/// Oyun ekranı açılana ve yükleme (GameLoading → GameReady) bitene kadar
/// bekler.
/// Bölüm verisi gerçek asset'ten okunduğu için gerçek zaman (runAsync) gerekir;
/// `settle` yalnızca zamanlanmış kare varken ilerler, bu yüzden burada
/// kullanılmaz.
Future<void> untilGameReady(WidgetTester tester, {int maxSteps = 200}) async {
  for (var i = 0; i < maxSteps; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 100));
    if (find.byType(GameView).evaluate().isNotEmpty) {
      final s = gameBloc(tester).state;
      if (s is GameReady) {
        await settle(tester);
        return;
      }
    }
  }
  fail('oyun ekranı ${maxSteps * 100} ms içinde hazır olmadı');
}

/// Bekleyen bir öğe (ör. rota değişimi) görünene kadar kare ilerletir.
Future<void> untilFound(
  WidgetTester tester,
  Finder finder, {
  int maxSteps = 200,
}) async {
  for (var i = 0; i < maxSteps && finder.evaluate().isEmpty; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(finder, findsWidgets);
  await settle(tester);
}

CarView carOf(GameReady s, int id) =>
    s.snapshot.cars.firstWhere((c) => c.id == id);

/// Tahta içinde (GameBoardArea) araç ekranda nerede: çerçeve kenar boşluğu
/// (_margin 20 + _inset 12, yatay ve dikey için aynı) + geometri dikdörtgeni.
const Offset _boardCarOrigin = Offset(20 + 12, 20 + 12);

/// Pan algılama eşiği (kTouchSlop × 2): sürüklemenin ilk bu kadarı araca
/// yansımaz; o yüzden fazladan mesafe verilir (kapı / sınır clamp'i taşmayı
/// zaten keser).
const double _panSlop = 36;

/// Aracı kendi ekseninde [cells] hücre sürükler (pozitif = sağ / aşağı).
/// Başlangıç noktası aracın merkezi (tahta geometrisinden; `find.byKey` iki
/// öğe bulur). Hareket küçük adımlarla verilir: gerçek parmak gibi pan
/// güncellemeleri üretir. Motor reddederse araç yerinde kalır; çağıran bunu
/// durum üzerinden doğrular.
Future<void> dragCar(WidgetTester tester, int carId, int cells) async {
  if (cells == 0) return;
  final s = gameReady(tester);
  final car = carOf(s, carId);
  final geo = _geometryOf(s);
  final unit = car.axis == CarAxis.horizontal
      ? const Offset(1, 0)
      : const Offset(0, 1);
  final sign = cells.isNegative ? -1.0 : 1.0;
  final travel = cells.abs() * geo.pitch + _panSlop + geo.pitch * 0.25;
  final start =
      tester.getTopLeft(find.byType(GameBoardArea)) +
      _boardCarOrigin +
      geo.carRect(car).center;
  final gesture = await tester.startGesture(start);
  await tester.pump();
  for (var moved = 0.0; moved < travel; moved += _stepPx) {
    final step = travel - moved < _stepPx ? travel - moved : _stepPx;
    await gesture.moveBy(unit * (sign * step));
    await tester.pump(const Duration(milliseconds: 16));
  }
  await gesture.up();
  await settle(tester, maxFrames: 60);
}

const double _stepPx = 8;

BoardGeometry _geometryOf(GameReady s) => BoardGeometry.fit(
  rows: s.snapshot.rows,
  cols: s.snapshot.cols,
  width: _boardInnerWidth,
  gap: _boardGap,
);

/// En fazla [cells] hücre, o yönde boş alan kadar sürükler; kullanılabilir
/// hücre sayısını döner.
Future<int> dragCarAsFarAs(WidgetTester tester, int carId, int cells) async {
  final s = gameReady(tester);
  final free = s.session.limitOf(carId, 1).free;
  final n = cells < free ? cells : free;
  if (n > 0) await dragCar(tester, carId, n);
  return n;
}

/// Gösterilen ipucunun yönü ve hücre sayısıyla aracı sürükler (`GameHint`).
Future<void> dragByHint(WidgetTester tester, GameHint hint) async {
  final sign = switch (hint.direction) {
    HintDirection.right || HintDirection.down => 1,
    HintDirection.left || HintDirection.up => -1,
  };
  await dragCar(tester, hint.car, sign * hint.cells);
}

/// Bütün araç konumlarının anlık görüntüsü (diğerlerinin değişmediğini
/// doğrulamak için).
Map<int, (int, int)> positionsOf(GameReady s) => {
  for (final c in s.snapshot.cars) c.id: (c.row, c.col),
};

/// Bütün araçların gövdeleri (yılan dahil konum karşılaştırması).
Map<int, List<(int, int)>> bodiesOf(GameReady s) => {
  for (final c in s.snapshot.cars) c.id: [...?c.body],
};

/// Yılanı bir hücre ilerletir (bloc olayıyla).
Future<void> snakeStep(
  WidgetTester tester,
  int car,
  (int, int) cell, {
  required bool fromTail,
}) async {
  gameBloc(
    tester,
  ).add(GameSnakeStepped(car, cell.$1, cell.$2, fromTail: fromTail));
  await tester.pump(const Duration(milliseconds: 400));
}

/// Yılanı çıkış yolu boyunca kapısından çıkarır.
Future<void> driveSnakeOut(WidgetTester tester, int car) async {
  for (var guard = 0; guard < 40; guard++) {
    if (find.byType(GameView).evaluate().isEmpty) return;
    final s = gameReady(tester);
    if (!s.snapshot.cars.any((c) => c.id == car)) return;
    final route = s.session.snakeRouteOf(car);
    if (route == null) fail('yılan $car için yol yok');
    final body = s.snapshot.cars.firstWhere((c) => c.id == car).body!;
    final end = route.fromTail ? body.last : body.first;
    final o = SnakeRules.outward(route.gate.side);
    final next = route.path.isEmpty
        ? (end.$1 + o.$1, end.$2 + o.$2)
        : route.path.first;
    await snakeStep(tester, car, next, fromTail: route.fromTail);
  }
  fail('yılan $car çıkmadı');
}

/// Boş komşusu olan ilk yılan ucunu bir hücre ilerletir (bloc olayıyla).
Future<void> snakeStepAny(WidgetTester tester) async {
  final s = gameReady(tester);
  for (final car in s.snapshot.cars) {
    if (!car.isSnake) continue;
    for (final fromTail in const [false, true]) {
      final steps = s.session.snakeStepsOf(car.id, fromTail: fromTail);
      if (steps.isEmpty) continue;
      final (r, c) = steps.first;
      gameBloc(tester).add(GameSnakeStepped(car.id, r, c, fromTail: fromTail));
      await tester.pump(const Duration(milliseconds: 400));
      return;
    }
  }
  fail('yılan adımı yok');
}
