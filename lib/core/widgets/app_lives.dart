import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:traffic_tangle/core/ads/app_ads.dart';
import 'package:traffic_tangle/core/ads/rewarded_life.dart';
import 'package:traffic_tangle/core/di/injection.dart';
import 'package:traffic_tangle/core/router/route_paths.dart';
import 'package:traffic_tangle/core/snackbar/app_snackbar.dart';
import 'package:traffic_tangle/core/utils/enum/snackbar_type.dart';
import 'package:traffic_tangle/core/widgets/app_clean_shell.dart';
import 'package:traffic_tangle/core/widgets/app_popup.dart';
import 'package:traffic_tangle/core/widgets/app_pressable.dart';
import 'package:traffic_tangle/data/repository/progress_repository.dart';
import 'package:traffic_tangle/domain/game/game_config.dart';
import 'package:traffic_tangle/domain/progress/lives.dart';
import 'package:traffic_tangle/generated/locale_keys.g.dart';

/// "mm:ss" geri sayım.
String formatLifeTimer(Duration d) {
  final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
  final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
  return d.inHours > 0 ? '${d.inHours}:$m:$s' : '$m:$s';
}

/// Canlı can durumu: ilerleme değişince ve saniyede bir yeniden çizer.
class LivesBuilder extends StatefulWidget {
  const LivesBuilder({required this.builder, super.key});

  final Widget Function(BuildContext context, LivesStatus status) builder;

  @override
  State<LivesBuilder> createState() => _LivesBuilderState();
}

class _LivesBuilderState extends State<LivesBuilder> {
  // Testlerde (kayıt yoksa) canlar dolu gösterilir.
  final ProgressRepository? _repo = getIt.isRegistered<ProgressRepository>()
      ? getIt<ProgressRepository>()
      : null;
  StreamSubscription<dynamic>? _sub;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    final repo = _repo;
    if (repo == null) return;
    _sub = repo.watchProgress().listen((_) {
      if (mounted) setState(() {});
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && (!repo.lives.isFull || repo.current.unlimitedUntil != 0))
        setState(() {});
    });
  }

  @override
  void dispose() {
    unawaited(_sub?.cancel());
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(
    context,
    _repo?.lives ?? const LivesStatus(GameConfig.maxLives, null),
  );
}

/// Üst bardaki can hapı: kalp, sayı ve (eksikse) sonraki cana kalan süre.
class AppLivesPill extends StatelessWidget {
  const AppLivesPill({this.onTap, super.key});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return LivesBuilder(
      builder: (context, l) => AppPressable(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(1, 1, 10, 1),
          decoration: homeStatDecoration,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              Stack(
                alignment: Alignment.center,
                children: [
                  Image.asset(
                    'assets/images/shop_heart.png',
                    width: 36,
                    height: 36,
                  ),
                  Text(
                    l.unlimited == null ? '${l.count}' : '∞',
                    style: AppCleanText.heavy(
                      14,
                    ).copyWith(shadows: AppCleanText.shadow),
                  ),
                ],
              ),
              Text(
                l.unlimited != null
                    ? formatLifeTimer(l.unlimited!)
                    : l.nextIn == null
                    ? LocaleKeys.lives_full.tr()
                    : formatLifeTimer(l.nextIn!),
                style: AppCleanText.heavy(
                  15,
                ).copyWith(shadows: AppCleanText.shadow),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bölüme girmeden önce can kontrolü: can varsa [onPlay], yoksa doldurma
/// penceresi.
abstract final class LivesGate {
  static Future<void> play(BuildContext context, VoidCallback onPlay) async {
    if (!getIt<ProgressRepository>().lives.isEmpty) return onPlay();
    final refilled = await showDialog<bool>(
      context: context,
      barrierColor: const Color(0x990A0826),
      builder: (_) => const NoLivesDialog(),
    );
    if ((refilled ?? false) && context.mounted) onPlay();
  }
}

/// "Canın kalmadı": sonraki cana kalan süre, coin ile doldurma ve (reklam
/// hazırsa) reklam izleyip 1 can kazanma.
class NoLivesDialog extends StatelessWidget {
  const NoLivesDialog({super.key, this.rewardedReady, this.watchAd});

  /// Ödüllü reklam hazır mı; varsayılan [AppAds.rewardedReady].
  final ValueListenable<bool>? rewardedReady;

  /// Reklamı gösterir, ödül kazanıldıysa canı ekler; varsayılan
  /// [RewardedLife.claim].
  final Future<bool> Function()? watchAd;

  Future<void> _watchAd(BuildContext context) async {
    final earned = await (watchAd ?? RewardedLife(getIt()).claim)();
    if (!context.mounted) return;
    if (earned) return Navigator.of(context).pop(true);
    AppSnackbar.show(
      context: context,
      text: LocaleKeys.lives_ad_not_finished.tr(),
      type: SnackBarType.failure,
    );
  }

  Future<void> _refill(BuildContext context) async {
    final ok = await getIt<ProgressRepository>().buyLivesRefill();
    if (!context.mounted) return;
    if (ok) return Navigator.of(context).pop(true);
    AppSnackbar.show(
      context: context,
      text: LocaleKeys.lives_not_enough_coins.tr(),
      type: SnackBarType.failure,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Material(
          type: MaterialType.transparency,
          child: CandyCard(
            theme: CandyTheme.timeout,
            onClose: () => Navigator.of(context).pop(false),
            child: LivesBuilder(
              builder: (context, l) => Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 16,
                children: [
                  CandyHeader(
                    art: Image.asset('assets/images/shop_heart.png'),
                    title: LocaleKeys.lives_empty_title.tr(),
                    body: l.nextIn == null
                        ? LocaleKeys.lives_full.tr()
                        : LocaleKeys.lives_next_in.tr(
                            args: [formatLifeTimer(l.nextIn!)],
                          ),
                  ),
                  // "Reklam izle" yalnız reklam yüklüyken görünür
                  ValueListenableBuilder<bool>(
                    valueListenable:
                        rewardedReady ?? AppAds.instance.rewardedReady,
                    builder: (context, adReady, _) => Column(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 14,
                      children: [
                        if (adReady)
                          CandyButton(
                            label: LocaleKeys.lives_watch_ad.tr(),
                            style: AppPopupButtonStyle.secondary,
                            symbol: Icons.ondemand_video_rounded,
                            onTap: () => _watchAd(context),
                          ),
                        CandyButton(
                          label: LocaleKeys.lives_refill.tr(),
                          style: AppPopupButtonStyle.green,
                          price: GameConfig.livesRefillPrice,
                          onTap: () => _refill(context),
                        ),
                        CandyButton(
                          label: LocaleKeys.lives_go_store.tr(),
                          symbol: Icons.storefront_rounded,
                          onTap: () {
                            Navigator.of(context).pop(false);
                            context.go(RoutePaths.store.path);
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
