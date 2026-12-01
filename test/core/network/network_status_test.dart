import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traffic_tangle/core/network/network_status.dart';
import 'package:traffic_tangle/core/widgets/app_offline_banner.dart';

/// Kullanıcı kuralı (2026-10-21): internet varken çevrimdışı görünümü ASLA,
/// bir an bile görünmez. Bu testler o kuralın kanıtı — kalırsa teslim yok.
void main() {
  late StreamController<bool> link;
  late bool internet;
  late int probes;
  late NetworkStatus status;
  late List<bool> seen; // durumun aldığı her değer (bir an bile)

  Future<bool> probe() async {
    probes++;
    return internet;
  }

  setUp(() {
    link = StreamController<bool>();
    internet = true;
    probes = 0;
    seen = [];
    status = NetworkStatus(linkDown: link.stream, probe: probe);
    status.offline.addListener(() => seen.add(status.offline.value));
  });

  // Akışlar test zamanlayıcısının (fake async) içinde oluştu: kapanışlarını
  // burada beklemek takılır — yalnızca kapat.
  tearDown(() {
    status.dispose();
    unawaited(link.close());
  });

  /// [d] boyunca 100 ms adımlarla zaman ilerletir (zamanlayıcılar çalışır).
  Future<void> wait(WidgetTester tester, Duration d) async {
    for (var t = Duration.zero; t < d; t += const Duration(milliseconds: 100)) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('açılış: kanıt yokken çevrimiçi; yoklama bile yapılmaz', (
    tester,
  ) async {
    status.start();
    await wait(tester, const Duration(seconds: 10));
    expect(status.isOffline, isFalse);
    expect(probes, 0);
    expect(seen, isEmpty);
  });

  testWidgets('sinyal yarım saniye gidip gelir → hiçbir şey görünmez', (
    tester,
  ) async {
    status.start();
    await wait(tester, const Duration(seconds: 3)); // açılış sessizliği bitti
    link.add(true);
    await wait(tester, const Duration(milliseconds: 500));
    link.add(false);
    await wait(tester, const Duration(seconds: 10));
    expect(seen, isEmpty, reason: 'bir an bile çevrimdışı olmadı');
    expect(probes, 0);
  });

  testWidgets('Wi-Fi ↔ mobil geçişi: 2,5 sn "yok" → hiçbir şey görünmez', (
    tester,
  ) async {
    status.start();
    await wait(tester, const Duration(seconds: 3));
    link.add(true);
    await wait(tester, const Duration(milliseconds: 2500));
    link.add(false);
    await wait(tester, const Duration(seconds: 10));
    expect(seen, isEmpty);
  });

  testWidgets('sinyal "yok" diyor ama internet var (yanlış sinyal) → '
      'çevrimiçi kalır', (tester) async {
    status.start();
    await wait(tester, const Duration(seconds: 3));
    link.add(true);
    await wait(tester, const Duration(seconds: 10));
    expect(probes, greaterThan(0));
    expect(seen, isEmpty);
  });

  testWidgets('arka plandan dönüş: ilk 2 sn içindeki "yok" sayılmaz', (
    tester,
  ) async {
    status.start();
    await wait(tester, const Duration(seconds: 3));
    internet = false; // gerçekten yoksa bile önce sessizlik süresi
    status.didChangeAppLifecycleState(AppLifecycleState.resumed);
    link.add(true);
    await wait(tester, const Duration(milliseconds: 1500));
    link.add(false);
    internet = true;
    await wait(tester, const Duration(seconds: 10));
    expect(seen, isEmpty);
  });

  testWidgets('gerçekten internet yok → 3 sn sonra çevrimdışı; ilk başarılı '
      'istekte HEMEN çevrimiçi + yeniden bağlandı olayı', (tester) async {
    final reconnected = <void>[];
    final sub = status.reconnected.listen(reconnected.add);
    status.start();
    await wait(tester, const Duration(seconds: 3));
    internet = false;
    link.add(true);
    await wait(tester, const Duration(seconds: 2));
    expect(status.isOffline, isFalse, reason: '3 sn dolmadı');
    await wait(tester, const Duration(seconds: 2));
    expect(status.isOffline, isTrue);
    internet = true;
    status.reportSuccess(); // bir istek cevap aldı
    expect(status.isOffline, isFalse, reason: 'beklemeden');
    await tester.pump();
    expect(reconnected, hasLength(1));
    expect(seen, [true, false]);
    unawaited(sub.cancel()); // beklenmez: test zamanlayıcısında takılır
  });

  testWidgets('çevrimdışıyken sinyal döner → yoklama → çevrimiçi', (
    tester,
  ) async {
    status.start();
    await wait(tester, const Duration(seconds: 3));
    internet = false;
    link.add(true);
    await wait(tester, const Duration(seconds: 4));
    expect(status.isOffline, isTrue);
    internet = true;
    link.add(false);
    await wait(tester, const Duration(milliseconds: 200));
    expect(status.isOffline, isFalse);
  });

  testWidgets('çevrimdışıyken arka planda yeniden bakılır (5 sn)', (
    tester,
  ) async {
    status.start();
    await wait(tester, const Duration(seconds: 3));
    internet = false;
    link.add(true);
    await wait(tester, const Duration(seconds: 4));
    expect(status.isOffline, isTrue);
    internet = true; // sinyal olayı gelmese de
    await wait(tester, const Duration(seconds: 6));
    expect(status.isOffline, isFalse);
  });

  testWidgets('istek ağ hatası tek başına + internet var (sunucu yavaş) → '
      'çevrimiçi kalır', (tester) async {
    status.start();
    await wait(tester, const Duration(seconds: 3));
    status.reportFailure();
    await wait(tester, const Duration(seconds: 10));
    expect(probes, 1);
    expect(seen, isEmpty);
  });

  testWidgets('şerit: kısa kesintide hiç çizilmez', (tester) async {
    status.start();
    await tester.pumpWidget(
      MaterialApp(
        home: AppOfflineBanner(
          text: 'Çevrimdışısın',
          offline: status.offline,
          child: const Scaffold(body: Text('içerik')),
        ),
      ),
    );
    await wait(tester, const Duration(seconds: 3));
    for (var i = 0; i < 5; i++) {
      link.add(true);
      await wait(tester, const Duration(milliseconds: 800));
      expect(find.text('Çevrimdışısın'), findsNothing);
      link.add(false);
      await wait(tester, const Duration(milliseconds: 400));
      expect(find.text('Çevrimdışısın'), findsNothing);
    }
  });
}
