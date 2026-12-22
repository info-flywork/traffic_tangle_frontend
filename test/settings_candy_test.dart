import 'package:flutter/cupertino.dart' show CupertinoSwitch;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traffic_tangle/core/widgets/app_clean_shell.dart';
import 'package:traffic_tangle/presentation/settings/bloc/settings_state.dart';
import 'package:traffic_tangle/presentation/settings/view/settings_view.dart';

void main() {
  testWidgets('Ayarlar küçük ekranda kayar ve üç anahtar bağımsız çalışır', (
    t,
  ) async {
    await t.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => t.binding.setSurfaceSize(null));
    final taps = <int>[];
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SettingsLoadedBody(
            state: const SettingsLoaded(version: '1.0'),
            onSoundToggle: () => taps.add(1),
            onMusicToggle: () => taps.add(2),
            onVibrationToggle: () => taps.add(3),
            onLanguageTap: () => taps.add(4),
            onPrivacyTap: () => taps.add(5),
            onRestoreTap: () => taps.add(6),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(t.widget<AppTabBar>(find.byType(AppTabBar)).active, AppTab.settings);
    for (var i = 0; i < 3; i++) {
      final sw = find.byType(CupertinoSwitch).at(i);
      await t.ensureVisible(sw);
      await t.pumpAndSettle();
      await t.tap(sw);
      await t.pumpAndSettle();
    }
    expect(taps, [1, 2, 3]);
    await t.drag(find.byType(ListView), const Offset(0, -550));
    await t.pumpAndSettle();
    await t.tap(find.byIcon(Icons.chevron_right_rounded).last);
    await t.pumpAndSettle();
    expect(taps.last, 5);
    expect(t.takeException(), isNull);
  });
}
