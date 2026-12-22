import 'package:flutter_test/flutter_test.dart';
import 'package:traffic_tangle/core/ads/interstitial_pacing.dart';

void main() {
  late DateTime now;
  late InterstitialPacing pacing;

  setUp(() {
    now = DateTime(2026, 12, 22, 12);
    pacing = InterstitialPacing(now: () => now);
  });

  /// [level] bitti; her bölüm [step] sürer.
  bool finish(
    int level, {
    bool noAds = false,
    Duration step = const Duration(minutes: 2),
  }) {
    now = now.add(step);
    return pacing.onLevelFinished(levelNumber: level, noAds: noAds);
  }

  test('ilk 5 bölümde reklam yok, 6. bölümde ilk reklam', () {
    for (var level = 1; level <= 5; level++) {
      expect(finish(level), isFalse, reason: 'bölüm $level');
    }
    expect(finish(6), isTrue);
  });

  test('reklamdan sonra en az 3 bölüm biter', () {
    for (var level = 1; level <= 6; level++) {
      finish(level);
    }
    pacing.markShown();
    // süre kuralı engel olmasın: her bölüm 5 dk
    const long = Duration(minutes: 5);
    expect(finish(7, step: long), isFalse);
    expect(finish(8, step: long), isFalse);
    expect(finish(9, step: long), isTrue);
  });

  test('3 bölüm bitse de 3 dakika dolmadan reklam yok', () {
    for (var level = 1; level <= 6; level++) {
      finish(level);
    }
    pacing.markShown();
    const quick = Duration(seconds: 50);
    expect(finish(7, step: quick), isFalse);
    expect(finish(8, step: quick), isFalse);
    expect(finish(9, step: quick), isFalse, reason: '2 dk 30 sn geçti');
    expect(finish(10, step: quick), isTrue, reason: '3 dk 20 sn geçti');
  });

  test('tam 3 dakika ve 3 bölüm sınırı reklama izin verir', () {
    for (var level = 1; level <= 6; level++) {
      finish(level);
    }
    pacing.markShown();
    expect(finish(7, step: const Duration(minutes: 1)), isFalse);
    expect(finish(8, step: const Duration(minutes: 1)), isFalse);
    expect(finish(9, step: const Duration(minutes: 1)), isTrue);
  });

  test('reklam hazır değilse (gösterilmedi) sıradaki bölümde yeniden denenir',
      () {
    for (var level = 1; level <= 6; level++) {
      finish(level);
    }
    // markShown çağrılmadı: sayaç sıfırlanmaz
    expect(finish(7), isTrue);
  });

  test('reklamsız pakette geçiş reklamı hiç çıkmaz', () {
    for (var level = 1; level <= 30; level++) {
      expect(finish(level, noAds: true), isFalse, reason: 'bölüm $level');
    }
  });

  test('eski bir bölümü (1-5) tekrar oynamak reklam açmaz', () {
    for (var level = 1; level <= 10; level++) {
      finish(level);
    }
    expect(finish(3), isFalse);
  });
}
