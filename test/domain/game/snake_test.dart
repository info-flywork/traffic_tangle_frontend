import 'package:flutter_test/flutter_test.dart';
import 'package:traffic_tangle/domain/game/game_events.dart';
import 'package:traffic_tangle/domain/game/game_session.dart';
import 'package:traffic_tangle/domain/game/level.dart';
import 'package:traffic_tangle/domain/game/board.dart';
import 'package:traffic_tangle/domain/game/solver.dart';
import 'package:traffic_tangle/domain/game/game_snapshot.dart';

void main() {
  // r: dikey kırmızı (0. sütun, 2–3. satır) mavi yılanın kapısını kapatır.
  LevelDefinition level() => LevelDefinition.parse(
    number: 1,
    board: [
      '.......',
      '.......',
      'r......',
      'r......',
      '.......',
      '.......',
      '.......',
    ],
    gates: ['R@top:0', 'B@left:3'],
    snakes: [
      (CarColor.blue, [(3, 1), (3, 2), (4, 2), (5, 2), (5, 3)]),
    ],
  );

  test('Yanlış kapı kontrolü iki uçta dış rengi kullanır, duvarı ayırır', () {
    final s = GameSession(
      LevelDefinition(
        number: 99,
        timeLimitSeconds: 60,
        rows: 3,
        cols: 3,
        cars: [
          CarSpec.snake(
            id: 0,
            color: CarColor.red,
            shell: CarColor.blue,
            body: const [(1, 0), (1, 1), (1, 2)],
          ),
        ],
        gates: const [
          Gate(id: 0, side: GateSide.left, index: 1, color: CarColor.blue),
          Gate(id: 1, side: GateSide.right, index: 1, color: CarColor.red),
        ],
      ),
    );
    expect(s.isWrongSnakeGate(0, (0, -1), fromTail: false), isFalse);
    expect(s.isWrongSnakeGate(0, (0, 1), fromTail: true), isTrue);
    expect(s.isWrongSnakeGate(0, (1, 0), fromTail: true), isFalse);
  });

  test('yolu kapalı yılan reddedilir, yol açılınca kıvrılarak çıkar', () {
    final s = GameSession(level());
    // Kuyruk ucu da (5,3) kırmızının arkasından dolaşamaz: (3,0) dolu.
    expect(s.play(const SlideMove(1, 1)).rejected, isTrue);
    expect(
      s.play(const SlideMove(0, -9)).events.whereType<CarExited>(),
      hasLength(1),
    );
    final out = s.play(const SlideMove(1, 1));
    expect(out.events.whereType<CarExited>().single.car, 1);
    expect(out.cleared, isTrue);
  });

  test('yılan kaymaz, diğer araçlar gövdesinden geçemez', () {
    final s = GameSession(level());
    expect(s.limitOf(1, 1).free, 0);
    // Kırmızı aşağı: (4,0) boş, (5,0) boş, (6,0) boş → 3 hücre (yılan 0. sütunda değil).
    expect(s.limitOf(0, 1).free, 3);
  });

  test('çözücü yılanlı bölümü çözer', () {
    final s = GameSession(level());
    expect(s.solver.solve(TrafficBoard(level())), isNotNull);
  });

  test('yılan parmakla adım adım gider, gövde izler, kapıdan çıkar', () {
    final s = GameSession(level());
    // Baş (3,1) yukarı (2,1): gövde izler, kuyruk (5,3) boşalır.
    expect(s.playSnakeStep(1, (2, 1), fromTail: false).rejected, isFalse);
    var body = s.snapshot.cars.firstWhere((c) => c.id == 1).body!;
    expect(body, [(2, 1), (3, 1), (3, 2), (4, 2), (5, 2)]);
    // Dolu hücreye (kırmızı 2,0) adım reddedilir.
    expect(s.playSnakeStep(1, (2, 0), fromTail: false).rejected, isTrue);
    // Kuyruk geri: (5,2) → (5,3).
    expect(s.playSnakeStep(1, (5, 3), fromTail: true).rejected, isFalse);
    body = s.snapshot.cars.firstWhere((c) => c.id == 1).body!;
    expect(body.first, (3, 1));
    // Kırmızı çıkar; baş kapı ağzına (3,0) girince yılan kendiliğinden çıkar.
    s.play(const SlideMove(0, -9));
    final out = s.playSnakeStep(1, (3, 0), fromTail: false);
    expect(out.events.whereType<CarExited>().single.car, 1);
  });

  test('kayıt yılan gövdesini saklar', () {
    final s = GameSession(level())..playSnakeStep(1, (2, 1), fromTail: false);
    final restored = GameSession.fromJson(level(), s.toJson());
    expect(
      restored.snapshot.cars.firstWhere((c) => c.id == 1).body,
      [(2, 1), (3, 1), (3, 2), (4, 2), (5, 2)],
    );
  });

  test(
    'iki renkli yılan: önce çerçeve kapısında çerçeveyi bırakır, sonra çıkar',
    () {
      final level = LevelDefinition(
        number: 99,
        rows: 3,
        cols: 4,
        cars: [
          CarSpec.snake(
            id: 0,
            color: CarColor.red,
            shell: CarColor.blue,
            body: const [(1, 1), (1, 2)],
          ),
        ],
        gates: const [
          Gate(id: 0, side: GateSide.left, index: 1, color: CarColor.blue),
          Gate(id: 1, side: GateSide.right, index: 1, color: CarColor.red),
        ],
        timeLimitSeconds: 60,
      );
      // Çerçeveliyken kırmızı kapı geçirmez: çözücü önce maviye gider.
      final solution = const Solver().solve(TrafficBoard(level))!;
      expect(solution.steps.whereType<ExitStep>().map((e) => e.peel), [
        true,
        false,
      ]);

      final s = GameSession(level);
      var out = s.playSnakeStep(0, (1, 0), fromTail: false);
      expect(out.events.whereType<ShellPeeled>().single.shell, CarColor.blue);
      expect(s.snapshot.cars.single.shell, isNull);
      expect(s.playSnakeStep(0, (1, 2), fromTail: true).rejected, isFalse);
      out = s.playSnakeStep(0, (1, 3), fromTail: true);
      expect(out.events.whereType<CarExited>().single.car, 0);
      expect(s.status, SessionStatus.cleared);
    },
  );
}
