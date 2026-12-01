import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traffic_tangle/core/snackbar/app_snackbar.dart';
import 'package:traffic_tangle/core/utils/enum/snackbar_type.dart';
import 'package:traffic_tangle/core/widgets/app_empty_state.dart';
import 'package:traffic_tangle/core/widgets/app_entrance.dart';
import 'package:traffic_tangle/core/widgets/app_offline_banner.dart';
import 'package:traffic_tangle/core/widgets/app_pressable.dart';

Widget _app(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  testWidgets('snackbar: Geri al eylemi çalışır ve snackbar kapanır', (
    tester,
  ) async {
    var undone = 0;
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => AppSnackbar.show(
              context: context,
              text: 'Silindi',
              type: SnackBarType.info,
              actionLabel: 'Geri al',
              onAction: () => undone++,
              duration: const Duration(seconds: 5),
            ),
            child: const Text('sil'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('sil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Geri al'));
    await tester.pumpAndSettle();
    expect(undone, 1);
    expect(find.text('Silindi'), findsNothing);
  });

  testWidgets('liste girişi: ilk 8 öğe kademeli belirir, bekleyen zamanlayıcı '
      'kalmaz', (tester) async {
    await tester.pumpWidget(
      _app(
        ListView(
          children: [
            for (var i = 0; i < 10; i++)
              AppEntrance(index: i, child: Text('öğe $i')),
          ],
        ),
      ),
    );
    final first = tester.widget<FadeTransition>(
      find
          .ancestor(
            of: find.text('öğe 0'),
            matching: find.byType(FadeTransition),
          )
          .first,
    );
    expect(first.opacity.value, lessThan(1));
    await tester.pumpAndSettle();
    expect(first.opacity.value, 1);
  });

  testWidgets('basma efekti: basılıyken küçülür, bırakınca eylem çalışır', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _app(
        Center(
          child: AppPressable(
            onTap: () => taps++,
            child: const SizedBox(width: 100, height: 50, child: Text('kart')),
          ),
        ),
      ),
    );
    final g = await tester.startGesture(tester.getCenter(find.text('kart')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale,
      0.97,
    );
    await g.up();
    await tester.pumpAndSettle();
    expect(taps, 1);
    expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1);
  });

  testWidgets('çevrimdışı şeridi bağlantıya göre belirir / kaybolur', (
    tester,
  ) async {
    final offline = ValueNotifier(false);
    await tester.pumpWidget(
      MaterialApp(
        home: AppOfflineBanner(
          text: 'Çevrimdışısın',
          offline: offline,
          child: const Scaffold(body: Text('içerik')),
        ),
      ),
    );
    expect(find.text('Çevrimdışısın'), findsNothing);
    offline.value = true;
    await tester.pumpAndSettle();
    expect(find.text('Çevrimdışısın'), findsOneWidget);
    expect(find.text('içerik'), findsOneWidget, reason: 'içerik kalır');
    offline.value = false;
    await tester.pumpAndSettle();
    expect(find.text('Çevrimdışısın'), findsNothing);
  });

  testWidgets('boş durum birincil eyleme yönlendirir', (tester) async {
    var created = false;
    await tester.pumpWidget(
      _app(
        AppEmptyState(
          title: 'Henüz CV yok',
          message: 'İlk CV’ni 2 dakikada oluştur',
          actionLabel: 'CV oluştur',
          onAction: () => created = true,
        ),
      ),
    );
    await tester.tap(find.text('CV oluştur'));
    expect(created, isTrue);
  });
}
