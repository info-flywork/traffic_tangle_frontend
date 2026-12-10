import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:traffic_tangle/core/theme/app_text_styles.dart';
import 'package:traffic_tangle/core/widgets/app_clean_shell.dart';
import 'package:traffic_tangle/core/widgets/app_lives.dart';
import 'package:traffic_tangle/core/widgets/app_popup.dart';
import 'package:traffic_tangle/core/widgets/app_pressable.dart';
import 'package:traffic_tangle/data/model/progress/booster_type.dart';
import 'package:traffic_tangle/domain/game/game_config.dart';
import 'package:traffic_tangle/domain/store/store_catalog.dart';
import 'package:traffic_tangle/generated/assets.gen.dart';
import 'package:traffic_tangle/generated/locale_keys.g.dart';
import 'package:traffic_tangle/presentation/store/bloc/store_bloc.dart';
import 'package:traffic_tangle/presentation/store/bloc/store_event.dart';
import 'package:traffic_tangle/presentation/store/bloc/store_state.dart';

part 'mixin/store_view_mixin.dart';
part 'widgets/store_dialogs.dart';
part 'widgets/store_tiles.dart';

/// Figma Redesign – Clean · 04 Store: reklamları kaldır, altın paketleri,
/// güçlendiriciler; onay / başarı / yetersiz altın popup'ları.
class StoreView extends StatefulWidget {
  const StoreView({super.key});

  @override
  State<StoreView> createState() => _StoreViewState();
}

class _StoreViewState extends State<StoreView> with StoreViewMixin {
  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Scaffold(
      body: BlocConsumer<StoreBloc, StoreState>(
        listenWhen: (a, b) => a.result != b.result && b.result != null,
        listener: onResult,
        builder: (context, state) {
          return AppCleanShell(
            active: AppTab.store,
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(16, top + 8, 16, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          LocaleKeys.store_title.tr(),
                          style: AppCleanText.title,
                        ),
                      ),
                      const AppLivesPill(),
                      const SizedBox(width: 8),
                      AppCoinStatPill(coins: state.progress.coins),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    children: [
                      // Reklam şimdilik yok; reklam gelince geri açılacak.
                      // _StoreItem(
                      //   art: Assets.images.imgStoreNoads,
                      //   title: LocaleKeys.store_remove_ads_title.tr(),
                      //   body: LocaleKeys.store_remove_ads_body.tr(),
                      //   price: const _PriceLabel(
                      //     text: StoreCatalog.removeAdsPrice,
                      //   ),
                      //   onTap: onRemoveAds,
                      // ),
                      AppSectionHeader(LocaleKeys.lives_store_title.tr()),
                      _LivesStoreCard(onTap: onBuyLives),
                      AppSectionHeader(LocaleKeys.store_section_coins.tr()),
                      _TileRow(
                        children: [
                          for (final (i, p) in StoreCatalog.coinPacks.indexed)
                            _ShopTile(
                              art: _packArt[i],
                              label: LocaleKeys.store_pack_coins.tr(
                                args: [_thousands(p.coins)],
                              ),
                              badge: switch (p.badge) {
                                StoreBadge.bonus20 =>
                                  LocaleKeys.store_badge_bonus.tr(),
                                StoreBadge.bestValue =>
                                  LocaleKeys.store_badge_best_short.tr(),
                                null => null,
                              },
                              price: _PriceLabel(
                                text: state.prices[p.id] ?? p.priceLabel,
                                small: true,
                              ),
                              onTap: () => onBuyPack(p),
                            ),
                        ],
                      ),
                      AppSectionHeader(LocaleKeys.store_section_boosters.tr()),
                      _TileRow(
                        children: [
                          for (final b in StoreCatalog.boosters)
                            _ShopTile(
                              art: _boosterArt(b.type),
                              label: _boosterName(b.type),
                              badge: '×${b.quantity}',
                              price: _PriceLabel(
                                text: '${b.price}',
                                coin: true,
                                small: true,
                              ),
                              onTap: () => onBoosterTap(b),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
