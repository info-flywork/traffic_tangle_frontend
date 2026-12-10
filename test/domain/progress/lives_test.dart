import 'package:flutter_test/flutter_test.dart';
import 'package:traffic_tangle/data/model/progress/player_progress.dart';
import 'package:traffic_tangle/domain/progress/lives.dart';

void main() {
  final t0 = DateTime(2026, 12, 9, 12);
  const full = PlayerProgress();

  test('full lives: no timer', () {
    final s = Lives.status(full, t0);
    expect(s.count, 5);
    expect(s.nextIn, isNull);
  });

  test('losing a life starts the 30 min timer', () {
    final p = Lives.lose(full, t0);
    expect(p.lives, 4);
    final s = Lives.status(p, t0.add(const Duration(minutes: 10)));
    expect(s.count, 4);
    expect(s.nextIn, const Duration(minutes: 20));
  });

  test('one life comes back every 30 minutes, capped at 5', () {
    var p = full;
    for (var i = 0; i < 5; i++) {
      p = Lives.lose(p, t0);
    }
    expect(p.lives, 0);
    expect(Lives.status(p, t0.add(const Duration(minutes: 65))).count, 2);
    final later = Lives.status(p, t0.add(const Duration(hours: 10)));
    expect(later.count, 5);
    expect(later.nextIn, isNull);
  });

  test('losing while regenerating keeps the running timer', () {
    var p = Lives.lose(full, t0);
    p = Lives.lose(p, t0.add(const Duration(minutes: 20)));
    final s = Lives.status(p, t0.add(const Duration(minutes: 25)));
    expect(s.count, 3);
    expect(s.nextIn, const Duration(minutes: 5));
  });

  test('no life lost when empty', () {
    final empty = full.copyWith(
      lives: 0,
      livesUpdatedAtMs: t0.millisecondsSinceEpoch,
    );
    expect(Lives.lose(empty, t0).lives, 0);
  });

  test('fill refills to 5', () {
    final p = Lives.fill(full.copyWith(lives: 1, livesUpdatedAtMs: 1));
    expect(p.lives, 5);
    expect(p.livesUpdatedAtMs, 0);
  });
}
