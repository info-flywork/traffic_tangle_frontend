import 'package:flutter_test/flutter_test.dart';
import 'package:traffic_tangle/domain/game/game_config.dart';
import 'package:traffic_tangle/domain/game/game_events.dart';
import 'package:traffic_tangle/domain/game/game_session.dart';
import 'package:traffic_tangle/domain/game/game_snapshot.dart';
import 'package:traffic_tangle/domain/game/level.dart';
import 'package:traffic_tangle/domain/game/level_generator.dart';

/// 1/60 adımlarla [seconds] ilerletir, olayları toplar.
List<GameEvent> runClock(GameSession s, double seconds) {
  final events = <GameEvent>[];
  for (var i = 0; i < (seconds * 60).round(); i++) {
    events.addAll(s.advanceTime(1 / 60));
  }
  return events;
}

void main() {
  group('B01 öğretici', () {
    test('kırmızı sağa, mavi aşağı, sarı sola — bölüm biter', () {
      final s = GameSession(HandmadeLevels.straightDemo);
      // kırmızı (0): 3 boş hücre + kapı
      var out = s.play(const SlideMove(0, 4));
      expect(out.events.whereType<CarExited>().single.color, CarColor.red);
      expect(out.movesSpent, 4);
      // mavi (1): 1 hücre + kapı
      out = s.play(const SlideMove(1, 2));
      expect(out.events.whereType<CarExited>(), hasLength(1));
      // sarı otobüs (2): zaten kenarda, kapıdan çıkar
      out = s.play(const SlideMove(2, -1));
      expect(out.cleared, isTrue);
      expect(s.status, SessionStatus.cleared);
      expect(s.movesUsed, 7);
      expect(out.events.last, const LevelCleared(7));
    });

    test('öğreticide yalnızca gösterilen araç sürüklenir', () {
      final s = GameSession(HandmadeLevels.straightDemo)..restrictTo(0);
      final out = s.play(const SlideMove(1, 1));
      expect(
        out.events.single,
        const MoveRejected(1, RejectReason.tutorialLocked),
      );
      expect(s.canDrag(0), isTrue);
      expect(s.canDrag(1), isFalse);
    });
  });

  group('kayma ve hamle', () {
    test('her yeni hücre 1 hamle; duvarda durur', () {
      final s = GameSession(HandmadeLevels.straightDemo);
      final out = s.play(const SlideMove(0, -5)); // sol: 1 boş hücre, kapı yok
      expect(out.events.single, const CarMoved(0, -1));
      expect(s.movesUsed, 1);
      expect(s.snapshot.cars.first.col, 0);
    });

    test('yol kapalı → reddedilir, hamle düşmez', () {
      final level = LevelDefinition.parse(
        number: 99,
        board: const ['RRBB..', '......'],
        gates: const ['R@left:0', 'B@right:0'],
      );
      final s = GameSession(level);
      final out = s.play(const SlideMove(0, 2));
      expect(out.events.single, const MoveRejected(0, RejectReason.blocked));
      expect(s.movesUsed, 0);
    });

    test('yanlış renk kapı: araç geri döner, hamle sayılmaz', () {
      final level = LevelDefinition.parse(
        number: 99,
        board: const ['..BB..', '......'],
        gates: const ['R@left:0', 'B@right:0'],
      );
      final s = GameSession(level);
      final limit = s.limitOf(0, -1);
      expect(limit.free, 2);
      expect(limit.reachesGate, isTrue);
      final out = s.play(const SlideMove(0, -3));
      expect(out.events.single, isA<WrongGate>());
      expect(s.movesUsed, 0);
      expect(s.snapshot.cars.single.col, 2);
    });
  });

  group('B09 kilitli kapı', () {
    test('yeşil kapı 2 kırmızı çıkana kadar geçirmez, sonra açılır', () {
      final s = GameSession(HandmadeLevels.b09);
      // alttaki yeşil (4) kapıya: kilitli
      var out = s.play(const SlideMove(4, 2));
      final hit = out.events.single as GateLockedHit;
      expect(hit.progress, 0);
      expect(hit.gate.lock, const GateLock(color: CarColor.red, count: 2));
      expect(s.movesUsed, 0);

      s
        ..play(const SlideMove(2, -1)) // kırmızı 1 çıkar
        ..play(const SlideMove(1, -2)); // mavi yukarı ve çıkar
      out = s.play(const SlideMove(3, -5)); // kırmızı 2 çıkar
      expect(out.events.whereType<GateOpened>(), hasLength(1));
      expect(s.snapshot.gates.every((g) => g.isOpen), isTrue);

      out = s.play(const SlideMove(4, 2));
      expect(out.events.whereType<CarExited>(), hasLength(1));
    });

    test('ipucu: kırmızı ★ aracı sola kaydır (Figma)', () {
      final s = GameSession(HandmadeLevels.b09);
      final hint = s.findHint()!;
      expect(hint.color, CarColor.red);
      expect(hint.direction, HintDirection.left);
      expect(hint.exits, isTrue);
      expect(hint.gate!.side, GateSide.left);
      s.showHint(hint);
      expect(s.snapshot.hint, hint);
      s.play(const SlideMove(0, 0)); // reddedilen hamle vurguyu silmez
      expect(s.hint, hint);
      s.play(SlideMove(hint.car, -1));
      expect(s.hint, isNull);
    });
  });

  group('donmuş araç', () {
    final level = LevelDefinition.parse(
      number: 99,
      board: const ['RR....', '....BB', '......'],
      gates: const ['R@left:0', 'B@right:1'],
      frozen: const {1: 1},
    );

    test('kıpırdamaz, bir araç çıkınca çözülür', () {
      final s = GameSession(level);
      expect(
        s.play(const SlideMove(1, 1)).events.single,
        const MoveRejected(1, RejectReason.frozen),
      );
      expect(s.snapshot.cars[1].isFrozen, isTrue);
      final out = s.play(const SlideMove(0, -1));
      expect(out.events, contains(const CarThawed(1, CarColor.blue)));
      expect(s.play(const SlideMove(1, 1)).cleared, isTrue);
    });

    test(
      'Sihirli Çubuk donmuş aracı da uçurur; Renk Kutusu donmuşa dokunmaz',
      () {
        final s = GameSession(level);
        expect(s.colorBoxTargets(CarColor.blue), isEmpty);
        expect(
          s.useColorBox(CarColor.blue).events.single,
          const MoveRejected(null, RejectReason.noTarget),
        );
        final out = s.useMagicWand(1);
        expect(
          (out.events.first as CarExited).kind,
          ExitKind.magicWand,
        );
        expect(s.carsLeft, 1);
        expect(s.useColorBox(CarColor.red).cleared, isTrue);
      },
    );
  });

  group('hamle sınırı', () {
    test('kaldırıldı: hamle sınırı yok, hamleler bölümü bitirmez', () {
      final s = GameSession(HandmadeLevels.b07);
      expect(s.moveLimit, isNull);
      final events = <GameEvent>[];
      for (var i = 0; i < 20; i++) {
        events.addAll(s.play(SlideMove(3, i.isEven ? 1 : -1)).events);
      }
      expect(s.movesLeft, isNull);
      expect(events.whereType<LowMoves>(), isEmpty);
      expect(events.whereType<OutOfMoves>(), isEmpty);
      expect(s.isPlaying, isTrue);
    });
  });

  group('süre', () {
    test('1/60 döngüsüyle geri sayar, biter, +15 sn ile devam', () {
      final s = GameSession(HandmadeLevels.straightDemo);
      expect(s.clock.remaining, 84);
      final events = runClock(s, 84);
      expect(events.whereType<LowTime>(), hasLength(1));
      expect(events.last, const TimeUp(3));
      expect(s.status, SessionStatus.outOfTime);
      expect(s.advanceTime(1), isEmpty);
      s.addTime();
      expect(s.isPlaying, isTrue);
      expect(s.clock.remaining, closeTo(GameConfig.extraTimeSeconds, 0.01));
    });

    test('Süreyi Dondur 10 sn sayacı durdurur', () {
      final s = GameSession(HandmadeLevels.straightDemo);
      expect(s.freezeTime(), [const TimeFrozen(GameConfig.freezeSeconds)]);
      final events = runClock(s, 10);
      expect(s.clock.remaining, closeTo(84, 0.05));
      expect(events.whereType<FreezeEnded>(), hasLength(1));
      runClock(s, 4);
      expect(s.clock.remaining, closeTo(80, 0.05));
    });
  });

  test('kayıt → geri yükleme aynı tahtayı verir', () {
    final s = GameSession(HandmadeLevels.b09)
      ..play(const SlideMove(2, -1))
      ..play(const SlideMove(1, -1));
    runClock(s, 5);
    final restored = GameSession.fromJson(HandmadeLevels.b09, s.toJson());
    expect(restored.snapshot, s.snapshot);
    expect(restored.movesUsed, s.movesUsed);
  });

  test('çözümsüz düzende ipucu yok', () {
    // mavi aracın hattında mavi kapı yok
    final level = LevelDefinition.parse(
      number: 99,
      board: const ['BB....', '......'],
      gates: const ['B@right:1'],
    );
    expect(GameSession(level).findHint(), isNull);
  });
}
