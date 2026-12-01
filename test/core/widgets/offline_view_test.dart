import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traffic_tangle/core/network/network_status.dart';
import 'package:traffic_tangle/core/widgets/app_error_state.dart';
import 'package:traffic_tangle/core/widgets/app_game_button.dart';
import 'package:traffic_tangle/core/widgets/app_offline_view.dart';

/// Tam ekran çevrimdışı görünümü: yalnızca veri yokken ve internet GERÇEKTEN
/// yokken; internet varken bir an bile görünmez; dönünce ekran kendiliğinden
/// yeniden yüklenir.
void main() {
  late StreamController<bool> link;
  late bool internet;
  late NetworkStatus status;
  late int retries;

  setUp(() {
    link = StreamController<bool>();
    internet = true;
    retries = 0;
    // start() test içinde (pumpError): zamanlayıcılar test saatine bağlı olsun
    status = NetworkStatus(linkDown: link.stream, probe: () async => internet);
  });

  tearDown(() {
    status.dispose();
    unawaited(link.close());
  });

  Future<void> wait(WidgetTester tester, Duration d) async {
    for (var t = Duration.zero; t < d; t += const Duration(milliseconds: 100)) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> pumpError(WidgetTester tester) {
    status.start();
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppErrorState(
            title: 'Yüklenemedi',
            retryLabel: 'Tekrar dene',
            onRetry: () => retries++,
            status: status,
          ),
        ),
      ),
    );
  }

  testWidgets('internet var: kısa kesintiler çevrimdışı ekranı göstermez', (
    tester,
  ) async {
    await pumpError(tester);
    await wait(tester, const Duration(seconds: 3));
    for (var i = 0; i < 4; i++) {
      link.add(true);
      await wait(tester, const Duration(milliseconds: 900));
      expect(find.byType(AppOfflineView), findsNothing);
      link.add(false);
      await wait(tester, const Duration(milliseconds: 300));
    }
    expect(find.text('Yüklenemedi'), findsOneWidget);
    expect(retries, 0);
  });

  testWidgets(
    'internet gerçekten yok → çevrimdışı ekranı; dönünce kendiliğinden '
    'yeniden yüklenir',
    (tester) async {
      await pumpError(tester);
      await wait(tester, const Duration(seconds: 3));
      internet = false;
      link.add(true);
      await wait(tester, const Duration(seconds: 2));
      expect(find.byType(AppOfflineView), findsNothing, reason: '3 sn dolmadı');
      await wait(tester, const Duration(seconds: 2));
      expect(find.byType(AppOfflineView), findsOneWidget);
      internet = true;
      link.add(false);
      await wait(tester, const Duration(milliseconds: 300));
      expect(find.byType(AppOfflineView), findsNothing);
      expect(retries, 1, reason: 'kullanıcı basmadan yeniden yükleme');
    },
  );

  testWidgets('çevrimdışı ekranında "Tekrar dene" de çalışır', (tester) async {
    await pumpError(tester);
    await wait(tester, const Duration(seconds: 3));
    internet = false;
    link.add(true);
    await wait(tester, const Duration(seconds: 4));
    expect(find.byType(AppOfflineView), findsOneWidget);
    await tester.tap(find.byType(AppGameButton));
    expect(retries, 1);
    internet = true; // bekleyen yeniden kontrol zamanlayıcısı kapansın
    link.add(false);
    await wait(tester, const Duration(milliseconds: 300));
  });
}
