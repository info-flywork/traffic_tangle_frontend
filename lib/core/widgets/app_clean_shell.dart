import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:traffic_tangle/core/di/injection.dart';
import 'package:traffic_tangle/core/router/route_paths.dart';
import 'package:traffic_tangle/core/theme/app_text_styles.dart';
import 'package:traffic_tangle/core/widgets/app_pressable.dart';
import 'package:traffic_tangle/core/widgets/world_background.dart';
import 'package:traffic_tangle/data/repository/progress_repository.dart';
import 'package:traffic_tangle/generated/assets.gen.dart';
import 'package:traffic_tangle/generated/locale_keys.g.dart';

/// Figma Redesign – Clean ortak parçaları: desenli arka plan, alt sekme
/// çubuğu, koyu coin hapı, başlık ve bölüm başlığı.
enum AppTab { store, home, settings }

abstract final class AppCleanText {
  static TextStyle heavy(double size) =>
      AppTextStyles.title24ExtraBold.copyWith(
        fontSize: size,
        fontWeight: FontWeight.w800,
        height: 1.15,
        color: Colors.white,
      );

  static const shadow = [
    Shadow(color: Color(0x8C0D1A4D), offset: Offset(0, 2)),
  ];

  /// 34 px ekran başlığı.
  static TextStyle get title => heavy(34).copyWith(shadows: shadow);
}

/// Arka plan + içerik + alt sekme çubuğu.
class AppCleanShell extends StatelessWidget {
  const AppCleanShell({
    required this.active,
    required this.child,
    this.onPlay,
    super.key,
  });

  final AppTab active;
  final Widget child;

  /// Ana sayfa sekmesi etkinken "BAŞLA" dokunuşu (sıradaki bölüm).
  final VoidCallback? onPlay;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFF3A3FD8),
      child: Stack(
        children: [
          Positioned.fill(
            child: worldBackground(
              getIt.isRegistered<ProgressRepository>()
                  ? getIt<ProgressRepository>().current.lastPlayedLevel
                  : 1,
            ).image(fit: BoxFit.cover),
          ),
          Column(
            children: [
              Expanded(child: child),
              AppTabBar(active: active, onPlay: onPlay),
            ],
          ),
        ],
      ),
    );
  }
}

/// Figma TabBar: lacivert sekmeler, etkin sekme yükseltilmiş sarı.
class AppTabBar extends StatelessWidget {
  const AppTabBar({required this.active, this.onPlay, super.key});

  final AppTab active;
  final VoidCallback? onPlay;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    Widget tab(AppTab t, AssetGenImage icon, String label, String path) {
      final on = t == active;
      void onTap() {
        if (!on) return context.go(path);
        if (t == AppTab.home) onPlay?.call();
      }

      final first = t == AppTab.store;
      return Expanded(
        child: Semantics(
          button: true,
          selected: on,
          label: label,
          child: AppPressable(
            onTap: onTap,
            child: on
                ? Container(
                    height: 112 + bottom,
                    padding: EdgeInsets.only(bottom: bottom + 10),
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(18),
                      ),
                      border: Border.all(
                        color: const Color(0xFF996100),
                        width: 2,
                      ),
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFFFFD440), Color(0xFFFFAD1A)],
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        icon.image(width: 84, height: 70),
                        Text(
                          label.toUpperCase(),
                          style: AppCleanText.heavy(
                            17,
                          ).copyWith(shadows: AppCleanText.shadow),
                        ),
                      ],
                    ),
                  )
                : Container(
                    height: 80 + bottom,
                    padding: EdgeInsets.only(top: 12, bottom: bottom),
                    alignment: Alignment.topCenter,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E3A70),
                      border: Border(
                        top: const BorderSide(
                          color: Color(0xFF112146),
                          width: 3,
                        ),
                        left: first
                            ? BorderSide.none
                            : const BorderSide(
                                color: Color(0xFF112146),
                                width: 2,
                              ),
                      ),
                    ),
                    child: icon.image(width: 56, height: 56),
                  ),
          ),
        ),
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        tab(
          AppTab.store,
          Assets.images.imgTabStore,
          LocaleKeys.section_select_tab_store.tr(),
          RoutePaths.store.path,
        ),
        tab(
          AppTab.home,
          Assets.images.imgTabPlay,
          LocaleKeys.section_select_tab_play.tr(),
          RoutePaths.sectionSelect.path,
        ),
        tab(
          AppTab.settings,
          Assets.images.imgTabSettings,
          LocaleKeys.section_select_tab_settings.tr(),
          RoutePaths.settings.path,
        ),
      ],
    );
  }
}

/// Figma StatPill (Coin): koyu hap, turuncu +, değer, coin.
class AppCoinStatPill extends StatelessWidget {
  const AppCoinStatPill({required this.coins, this.onPlus, super.key});

  final int coins;
  final VoidCallback? onPlus;

  @override
  Widget build(BuildContext context) {
    return AppPressable(
      onTap: onPlus,
      child: Container(
        padding: const EdgeInsets.fromLTRB(4, 4, 6, 4),
        decoration: BoxDecoration(
          color: const Color(0xFF181E3E),
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [
            BoxShadow(color: Color(0xFF080C1E), offset: Offset(0, 3)),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFFFF951E),
                borderRadius: BorderRadius.circular(8),
                boxShadow: const [
                  BoxShadow(color: Color(0xFFBE5A0A), offset: Offset(0, 2)),
                ],
              ),
              child: Text('+', style: AppCleanText.heavy(20)),
            ),
            Text(
              '$coins',
              style: AppCleanText.heavy(
                18,
              ).copyWith(shadows: AppCleanText.shadow),
            ),
            Assets.icons.icStatCoin.svg(width: 22, height: 22),
          ],
        ),
      ),
    );
  }
}

/// Figma SectionHeader: 15 px beyaz büyük harf, solda 16 px.
class AppSectionHeader extends StatelessWidget {
  const AppSectionHeader(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 0, 4),
      child: Text(
        title,
        style: AppCleanText.heavy(15).copyWith(shadows: AppCleanText.shadow),
      ),
    );
  }
}

/// Beyaz kart dekoru (18 px köşe, gölge + taban çizgisi).
const appCleanCardDecoration = BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.all(Radius.circular(18)),
  boxShadow: [
    BoxShadow(color: Color(0x400D0D40), offset: Offset(0, 8), blurRadius: 16),
    BoxShadow(color: Color(0xFFC4CEE2), offset: Offset(0, 5)),
  ],
);
