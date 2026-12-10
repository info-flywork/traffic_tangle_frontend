import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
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
import 'package:traffic_tangle/generated/assets.gen.dart';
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
      if (mounted && !repo.lives.isFull) setState(() {});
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
          padding: const EdgeInsets.fromLTRB(6, 4, 10, 4),
          decoration: BoxDecoration(
            color: const Color(0xFF181E3E),
            borderRadius: BorderRadius.circular(12),
            boxShadow: const [
              BoxShadow(color: Color(0xFF080C1E), offset: Offset(0, 3)),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              Stack(
                alignment: Alignment.center,
                children: [
                  Assets.images.imgHeart.image(width: 30, height: 30),
                  Text(
                    '${l.count}',
                    style: AppCleanText.heavy(
                      14,
                    ).copyWith(shadows: AppCleanText.shadow),
                  ),
                ],
              ),
              Text(
                l.nextIn == null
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

/// "Canın kalmadı": sonraki cana kalan süre ve coin ile doldurma.
class NoLivesDialog extends StatelessWidget {
  const NoLivesDialog({super.key});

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
          child: AppPopupCard(
            onClose: () => Navigator.of(context).pop(false),
            child: LivesBuilder(
              builder: (context, l) => Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 16,
                children: [
                  AppPopupHeader(
                    art: Assets.images.imgHeart.image(),
                    title: LocaleKeys.lives_empty_title.tr(),
                    body: l.nextIn == null
                        ? null
                        : LocaleKeys.lives_next_in.tr(
                            args: [formatLifeTimer(l.nextIn!)],
                          ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 14,
                    children: [
                      AppPopupButton(
                        label: LocaleKeys.lives_refill.tr(),
                        style: AppPopupButtonStyle.green,
                        price: GameConfig.livesRefillPrice,
                        onTap: () => _refill(context),
                      ),
                      AppPopupButton(
                        label: LocaleKeys.lives_go_store.tr(),
                        onTap: () {
                          Navigator.of(context).pop(false);
                          context.go(RoutePaths.store.path);
                        },
                      ),
                    ],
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
