import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:traffic_tangle/core/di/injection.dart';
import 'package:traffic_tangle/core/widgets/app_skeleton.dart';
import 'package:traffic_tangle/data/repository/progress_repository.dart';
import 'package:traffic_tangle/generated/locale_keys.g.dart';
import 'package:traffic_tangle/presentation/section_select/view/section_select_view.dart';
import 'package:traffic_tangle/presentation/level_complete/view/level_complete_view.dart';

import 'support/e2e_support.dart';

/// Öğreticiyi atla → şehir → OYNA → Süreyi Dondur (stoktan) → bölümü bitir →
/// "Bölüm tamamlandı" → şehre dön. Coin, yıldız, açılan bölüm ve güçlendirici
/// stoğu SUNUCUDAN geri gelmeli; şehir dönüşte iskelet göstermemeli (AR-28).
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('bölüm oyna + güçlendirici → sunucuda ilerleme ve stok', (
    tester,
  ) async {
    await launchFreshApp(tester);
    await untilGameReady(tester);
    await tapAndPump(tester, byText(LocaleKeys.game_skip_button));
    await pumpUntil(tester, find.byKey(const Key('city_play')));

    final before = await serverProgress(tester);
    expect(before.tutorialSeen, isTrue, reason: 'atlama sunucuya gitmedi');
    expect(before.completedLevels, isEmpty);

    await tapAndPump(tester, find.byKey(const Key('city_play')));
    await untilGameReady(tester);
    final s = gameReady(tester);
    expect(s.isTutorial, isFalse);
    final level = s.level.number;
    final freezeBefore = s.freezeCount;
    expect(freezeBefore, greaterThan(0));

    await tapAndPump(tester, find.byKey(const Key('game_tool_freeze')));
    expect(
      gameReady(tester).freezeCount,
      freezeBefore - 1,
      reason: 'Süreyi Dondur stoktan düşmedi',
    );

    await solveLevel(tester);
    await pumpUntil(tester, find.byType(LevelCompleteView));
    expect(byText(LocaleKeys.level_complete_title), findsOneWidget);

    final server = await serverProgress(tester);
    expect(server.completedLevels, contains(level));
    expect(server.highestUnlockedLevel, level + 1);
    expect(server.stars, before.stars + 1);
    expect(server.coins, before.coins + 50);
    expect(server.freezeTimeCount, before.freezeTimeCount - 1);

    // Yerel kayıt sunucudan yeniden kurulur (önbellek temizlenmiş gibi)
    final repo = getIt<ProgressRepository>();
    await repo.syncFromServer(bootstrap: false);
    expect(repo.current.coins, server.coins);
    expect(repo.current.completedLevels, contains(level));

    await tapAndPump(
      tester,
      byText(LocaleKeys.level_complete_back_to_city_cta),
    );
    await pumpUntil(tester, find.byType(SectionSelectView));
    await tester.pump();
    expect(
      find.byType(AppSkeleton),
      findsNothing,
      reason: 'şehre dönüşte iskelet görünmemeli',
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('city_coins')),
        matching: find.text('${server.coins}'),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
