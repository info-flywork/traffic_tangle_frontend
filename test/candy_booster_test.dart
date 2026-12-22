import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traffic_tangle/presentation/game/view/widgets/candy_booster.dart';

void main() {
  testWidgets('Dar ekranda dört rozet ve dokunma alanları korunur', (
    tester,
  ) async {
    final taps = <int>[];
    const names = ['freeze', 'wand', 'colorbox', 'hint'];
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 288,
            child: Row(
              spacing: 12,
              children: [
                for (var i = 0; i < 4; i++)
                  Expanded(
                    child: CandyBooster(
                      image: 'assets/images/candy_${names[i]}.png',
                      label: names[i],
                      count: [12, 3, 0, 0][i],
                      highlighted: i == 1,
                      free: i == 3,
                      onTap: () => taps.add(i),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final badge in ['12', '3', '+', '∞']) {
      expect(find.text(badge), findsOneWidget);
    }
    for (var i = 0; i < 4; i++) {
      final button = find.byType(CandyBooster).at(i);
      expect(tester.getSize(button).width, greaterThanOrEqualTo(44));
      await tester.tap(button);
      await tester.pumpAndSettle();
    }
    expect(taps, [0, 1, 2, 3]);
    expect(tester.takeException(), isNull);
  });
}
