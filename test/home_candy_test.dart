import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traffic_tangle/core/widgets/app_clean_shell.dart';
import 'package:traffic_tangle/data/model/world/world.dart';
import 'package:traffic_tangle/presentation/section_select/bloc/section_select_state.dart';
import 'package:traffic_tangle/presentation/section_select/view/section_select_view.dart';

void main() {
  testWidgets('Dar ekranda bölüm yolu ve Oyna aynı bölümü açar', (t) async {
    await t.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => t.binding.setSurfaceSize(null));
    final tapped = <int>[];
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SectionSelectLoadedBody(
            state: const SectionSelectLoaded(
              worlds: [
                World(number: 1, name: 'A', firstLevel: 1, levelCount: 200),
              ],
              completedLevels: {122},
              highestUnlockedLevel: 123,
              worldIndex: 0,
              coins: 1234567,
            ),
            onLevelTap: tapped.add,
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(t.widget<AppTabBar>(find.byType(AppTabBar)).active, AppTab.home);
    // Geçilmiş bölümler görünmez; yol oynanacak bölümden başlar.
    for (final past in ['120', '121', '122']) {
      expect(find.text(past), findsNothing);
    }
    expect(find.text('124'), findsOneWidget);
    await t.drag(find.byType(ListView), const Offset(0, -600));
    await t.pumpAndSettle();
    expect(find.text('122'), findsNothing);
    await t.tap(find.text('123'));
    await t.pumpAndSettle();
    await t.tap(find.byIcon(Icons.play_arrow_rounded).last);
    await t.pumpAndSettle();
    expect(tapped, [123, 123]);
    expect(t.takeException(), isNull);
  });
}
