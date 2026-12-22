import 'package:flutter_test/flutter_test.dart';
import 'package:traffic_tangle/core/game/drag_path.dart';

void main() {
  test('Parmak kalkınca uzak hedefe varana kadar ilerler', () {
    final path = DragPath()..add((1, 5), const Offset(55, 15));
    for (var i = 1; i < 5; i++) {
      expect(path.target((1, i), held: false), const Offset(55, 15));
    }
    expect(path.target((1, 5), held: false), isNull);
  });

  test('Hızlı dönüşte köşeyi korur ve aynı hücreyi tekrarlamaz', () {
    final path = DragPath()
      ..add((1, 2), const Offset(22, 15))
      ..add((1, 2), const Offset(25, 15))
      ..add((2, 2), const Offset(25, 25));
    expect(path.length, 2);
    expect(path.target((1, 1), held: false), const Offset(25, 15));
    expect(path.target((1, 2), held: false), const Offset(25, 25));
    expect(path.target((2, 2), held: false), isNull);
  });

  test('İptal edilince bekleyen yol silinir', () {
    final path = DragPath()..add((1, 2), const Offset(25, 15));
    path.clear();
    expect(path.target((1, 1), held: true), isNull);
  });
}
