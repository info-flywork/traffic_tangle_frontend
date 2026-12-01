/// Platformdan bağımsız tohumlu rastgele sayı üreteci (mulberry32).
///
/// Bölüm üretici her cihazda aynı tahtayı kurar; `dart:math` `Random`
/// platformlar arasında aynı diziyi garanti etmediği için kullanılmaz.
class SeededRandom {
  SeededRandom(int seed) : _state = seed & 0xFFFFFFFF;

  int _state;

  /// [0, 2^32) aralığında tamsayı.
  int nextUint32() {
    _state = (_state + 0x6D2B79F5) & 0xFFFFFFFF;
    var t = _state;
    t = _imul(t ^ (t >>> 15), t | 1);
    t ^= (t + _imul(t ^ (t >>> 7), t | 61)) & 0xFFFFFFFF;
    return (t ^ (t >>> 14)) & 0xFFFFFFFF;
  }

  /// [0, max) aralığında tamsayı.
  int nextInt(int max) {
    assert(max > 0, 'max pozitif olmalı');
    return nextUint32() % max;
  }

  /// [0, 1) aralığında ondalık.
  double nextDouble() => nextUint32() / 4294967296.0;

  /// Listeden rastgele öğe.
  T pick<T>(List<T> items) => items[nextInt(items.length)];

  /// Yerinde karıştırır (Fisher–Yates).
  void shuffle<T>(List<T> items) {
    for (var i = items.length - 1; i > 0; i--) {
      final j = nextInt(i + 1);
      final tmp = items[i];
      items[i] = items[j];
      items[j] = tmp;
    }
  }

  /// 32 bit işaretsiz çarpma (JS Math.imul karşılığı).
  static int _imul(int a, int b) {
    final aHi = (a >>> 16) & 0xFFFF;
    final aLo = a & 0xFFFF;
    final bHi = (b >>> 16) & 0xFFFF;
    final bLo = b & 0xFFFF;
    return ((aLo * bLo) + ((((aHi * bLo) + (aLo * bHi)) << 16) & 0xFFFFFFFF)) &
        0xFFFFFFFF;
  }
}
