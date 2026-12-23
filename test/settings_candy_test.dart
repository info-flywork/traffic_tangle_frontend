import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traffic_tangle/core/widgets/app_clean_shell.dart';
import 'package:traffic_tangle/core/widgets/app_popup.dart';
import 'package:traffic_tangle/core/widgets/app_pressable.dart';
import 'package:traffic_tangle/presentation/settings/bloc/settings_state.dart';
import 'package:traffic_tangle/presentation/settings/view/settings_view.dart';

void main() {
  Future<List<String>> pump(
    WidgetTester t, {
    Size size = const Size(320, 568),
    bool removeAds = true,
    bool privacyOptions = false,
    SettingsLoaded state = const SettingsLoaded(version: '1.0'),
  }) async {
    await t.binding.setSurfaceSize(size);
    addTearDown(() => t.binding.setSurfaceSize(null));
    final taps = <String>[];
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SettingsLoadedBody(
            state: state,
            onClose: () => taps.add('close'),
            onSoundToggle: () => taps.add('sound'),
            onMusicToggle: () => taps.add('music'),
            onVibrationToggle: () => taps.add('vibration'),
            onPrivacyTap: () => taps.add('privacy'),
            onSupportTap: () => taps.add('support'),
            onRestoreTap: () => taps.add('restore'),
            onRemoveAdsTap: removeAds ? () => taps.add('ads') : null,
            onPrivacyOptionsTap: privacyOptions
                ? () => taps.add('options')
                : null,
          ),
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 500));
    return taps;
  }

  final panel = find.descendant(
    of: find.byType(SingleChildScrollView),
    matching: find.byType(AppPressable),
  );

  Future<void> tapAll(WidgetTester t) async {
    for (var i = 0; i < panel.evaluate().length; i++) {
      await t.ensureVisible(panel.at(i));
      await t.pump(const Duration(milliseconds: 300));
      await t.tap(panel.at(i));
      await t.pump(const Duration(milliseconds: 300));
    }
  }

  testWidgets(
    'küçük ekranda her düğmeye ulaşılır, her biri kendi işini yapar',
    (
      t,
    ) async {
      final taps = await pump(t);
      expect(
        t.widget<AppTabBar>(find.byType(AppTabBar)).active,
        AppTab.settings,
      );
      await tapAll(t);
      expect(taps, [
        'sound',
        'music',
        'vibration',
        'privacy',
        'support',
        'restore',
        'ads',
        'close',
      ]);
      expect(find.byType(CandyCloseButton), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets('reklamlar kaldırıldıysa o düğme görünmez', (t) async {
    final taps = await pump(t, removeAds: false);
    await tapAll(t);
    expect(taps, isNot(contains('ads')));
    expect(taps, contains('restore'));
  });

  testWidgets('rıza gereken bölgede gizlilik seçenekleri eklenir', (t) async {
    final taps = await pump(t, privacyOptions: true);
    await tapAll(t);
    expect(taps, contains('options'));
    expect(t.takeException(), isNull);
  });

  testWidgets('geri yükleme sürerken ikinci dokunuş işlenmez', (t) async {
    final taps = await pump(
      t,
      state: const SettingsLoaded(restoring: true),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tapAll(t);
    expect(taps, isNot(contains('restore')));
  });
}
