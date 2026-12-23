import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:traffic_tangle/core/widgets/app_clean_shell.dart';
import 'package:traffic_tangle/data/model/progress/player_progress.dart';
import 'package:traffic_tangle/domain/store/store_catalog.dart';
import 'package:traffic_tangle/presentation/store/bloc/store_bloc.dart';
import 'package:traffic_tangle/presentation/store/bloc/store_event.dart';
import 'package:traffic_tangle/presentation/store/bloc/store_state.dart';
import 'package:traffic_tangle/presentation/store/view/store_view.dart';

class _Shop extends MockBloc<StoreEvent, StoreState> implements StoreBloc {}

void main() {
  testWidgets('Dar ekran ve mağazadan gelen altın paketi fiyatları', (t) async {
    await t.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => t.binding.setSurfaceSize(null));
    final b = _Shop();
    when(() => b.state).thenReturn(
      StoreState(
        progress: const PlayerProgress(coins: 1330),
        prices: {
          for (final p in StoreCatalog.goldPacks) p.id: 'TRY ${p.coins}',
        },
      ),
    );
    await t.pumpWidget(
      MaterialApp(
        home: BlocProvider<StoreBloc>.value(value: b, child: const StoreView()),
      ),
    );
    await t.pumpAndSettle();
    expect(
      t.getBottomLeft(find.byType(ListView)).dy,
      t.getTopLeft(find.byType(AppTabBar)).dy + AppTabBar.rise,
    );
    expect(t.widget<AppTabBar>(find.byType(AppTabBar)).active, AppTab.store);
    expect(t.takeException(), isNull);
    await t.tap(find.text('Reklamları Kaldır'));
    await t.pumpAndSettle();
    expect(find.textContaining('henüz satışta değil'), findsOneWidget);
    await t.tap(find.text('Kapat'));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.text('TRY 1000'), 180);

    await t.pumpAndSettle();
    for (final p in StoreCatalog.goldPacks) {
      final button = find.text('TRY ${p.coins}');
      await t.scrollUntilVisible(button, 180);
      await t.pumpAndSettle();
      expect(button, findsOneWidget);
      await t.tap(button);
      verify(() => b.add(StoreProductBought(p))).called(1);
    }
    // Alttaki eski "ALTIN PAKETLERİ" bölümü kaldırıldı.
    await t.drag(find.byType(ListView), const Offset(0, -2000));
    await t.pumpAndSettle();
    expect(find.text('store.section_coins'), findsNothing);
    expect(find.text('store.section_boosters'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
