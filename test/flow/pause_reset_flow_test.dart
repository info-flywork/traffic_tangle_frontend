@Tags(['flow'])
library;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traffic_tangle/presentation/section_select/view/section_select_view.dart';
import 'package:traffic_tangle/presentation/game/bloc/game_state.dart';
import 'package:traffic_tangle/presentation/game/game_args.dart';

import 'support/flow_harness.dart';
import 'support/game_flow_support.dart';

/// Duraklat kartı: Devam Et, üst bar yeniden başlat → Vazgeç (ilerleme
/// kalır), Yeniden Başla (başa döner), Bölümden Çık (ana sayfa).
void main() {
  setUp(() => setUpGameFlow(prefs: progressPrefs()));

  testWidgets('duraklat: devam, sıfırla vazgeç, yeniden başla, çık', (
    tester,
  ) async {
    await pumpGameWith(tester, const GameArgs.play(1));
    await untilGameReady(tester);

    // Intro'yu kapatmak için bir yılan adımı (boş komşusu olan ilk uç).
    final initial = positionsOf(gameReady(tester));
    await snakeStepAny(tester);
    expect(gameReady(tester).phase, GamePhase.playing);
    final movesBeforePause = gameReady(tester).snapshot.movesUsed;
    expect(movesBeforePause, greaterThan(0));

    // Duraklat → kart; "Devam et" kartı kapatır, hamle değişmez.
    await tapLabel(tester, 'game.pause'.tr());
    expect(gameReady(tester).phase, GamePhase.paused);
    await tapKey(tester, 'game.cta_resume');
    expect(gameReady(tester).phase, GamePhase.playing);
    expect(gameReady(tester).snapshot.movesUsed, movesBeforePause);

    // Üstteki yeniden başlat → onay kartı; "Vazgeç" ilerlemeyi bırakır.
    await tapLabel(tester, 'game.cta_reset_level'.tr());
    expect(gameReady(tester).phase, GamePhase.resetConfirm);
    await tapKey(tester, 'game.reset_cancel');
    expect(gameReady(tester).phase, GamePhase.playing);
    expect(gameReady(tester).snapshot.movesUsed, movesBeforePause);

    // Duraklat → Yeniden Başla: bölüm başa döner, araçlar ilk yerinde.
    await tapLabel(tester, 'game.pause'.tr());
    await tapKey(tester, 'game.cta_restart');
    final reset = gameReady(tester);
    expect(reset.phase, GamePhase.intro);
    expect(reset.snapshot.movesUsed, 0);
    expect(positionsOf(reset), initial);

    // Duraklat → Bölümden Çık: bölüm seçimi açılır.
    await tapLabel(tester, 'game.pause'.tr());
    await tapKey(tester, 'game.cta_exit_level');
    await untilFound(tester, find.byType(SectionSelectView));
    expect(tester.takeException(), isNull);
  });
}
