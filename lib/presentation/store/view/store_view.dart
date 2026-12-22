import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:traffic_tangle/core/router/route_paths.dart';
import 'package:traffic_tangle/core/widgets/app_clean_shell.dart';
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
part 'widgets/bundles.dart';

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
          return ColoredBox(
            color: const Color(0xFF111630),
            child: Stack(
              children: [
                Positioned.fill(
                  bottom:
                      AppTabBar.baseHeight +
                      MediaQuery.paddingOf(context).bottom,
                  child: Column(
                    children: [
                      _MarketHeader(top: top, coins: state.progress.coins),
                      Expanded(
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 520),
                            child: AbsorbPointer(
                              absorbing: state.busy,
                              child: ListView(
                                padding: const EdgeInsets.fromLTRB(
                                  9,
                                  14,
                                  9,
                                  26 + AppTabBar.rise,
                                ),
                                children: [
                                  for (final p in StoreCatalog.bundles)
                                    _BundleTile(
                                      product: p,
                                      price: state.prices[p.id],
                                      buy: () => onBuyPack(p),
                                    ),
                                  for (final start in [0, 3])
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        bottom: 14,
                                      ),
                                      child: Row(
                                        spacing: 8,
                                        children: [
                                          for (final p
                                              in StoreCatalog.goldPacks
                                                  .skip(start)
                                                  .take(3))
                                            Expanded(
                                              child: _BundleTile(
                                                product: p,
                                                price: state.prices[p.id],
                                                buy: () => onBuyPack(p),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 12,
                                    ),
                                    child: _word(
                                      LocaleKeys.store_section_boosters.tr(),
                                      21,
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 22),
                                    child: Row(
                                      spacing: 6,
                                      children: [
                                        for (final b in StoreCatalog.boosters)
                                          Expanded(
                                            child: _BoosterOffer(
                                              booster: b,
                                              onTap: () => onBoosterTap(b),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: _word(
                                      LocaleKeys.store_section_coins.tr(),
                                      21,
                                    ),
                                  ),
                                  Row(
                                    spacing: 9,
                                    children: [
                                      for (final (i, p)
                                          in StoreCatalog.coinPacks.indexed)
                                        Expanded(
                                          child: _CoinPack(
                                            index: i,
                                            product: p,
                                            price:
                                                state.prices[p.id] ??
                                                p.priceLabel,
                                            onTap: () => onBuyPack(p),
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (state.busy)
                        const LinearProgressIndicator(minHeight: 3),
                    ],
                  ),
                ),
                const Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: AppTabBar(active: AppTab.store),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
