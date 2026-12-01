import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:traffic_tangle/core/widgets/app_cream_card.dart';
import 'package:traffic_tangle/core/widgets/app_game_button.dart';
import 'package:traffic_tangle/generated/assets.gen.dart';
import 'package:traffic_tangle/generated/colors.gen.dart';

/// Tam ekran çevrimdışı görünümü — ekranın hiç verisi yokken ve internet
/// GERÇEKTEN yokken (`NetworkStatus` kanıtladığında) `AppErrorState` bunu
/// kendiliğinden gösterir; internet dönünce ekran kendiliğinden yeniden
/// yüklenir.
/// Veri varken bu görünmez: içerik kalır, üstte `AppOfflineBanner` şeridi.
///
/// Tasarımda "bağlantı yok" karesi yok; oyunun kendi dili: şehir zemini +
/// krem modal kart (`AppCreamCard` / `AppCardHeader` / `AppCardBadge`) +
/// 3B `AppGameButton`. Sınıf adı ve parametreler değişmez.
class AppOfflineView extends StatelessWidget {
  const AppOfflineView({
    required this.onRetry,
    this.title,
    this.message,
    this.retryLabel,
    super.key,
  });

  final VoidCallback onRetry;

  /// Varsayılanlar ortak çevirilerden (`common.offline_title` …).
  final String? title;
  final String? message;
  final String? retryLabel;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: Assets.images.imgBgCity.image(
            fit: BoxFit.cover,
            cacheWidth:
                (MediaQuery.sizeOf(context).width *
                        MediaQuery.devicePixelRatioOf(context))
                    .round(),
          ),
        ),
        const Positioned.fill(
          child: ColoredBox(color: ColorName.colorOrange900A75),
        ),
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 350),
              child: AppCreamCard(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppCardHeader(
                      badge: AppCardBadge(
                        child: Assets.icons.icRestart.svg(width: 48),
                      ),
                      title: title ?? 'common.offline_title'.tr(),
                      body: message ?? 'common.offline_message'.tr(),
                    ),
                    const SizedBox(height: 16),
                    AppGameButton(
                      label: retryLabel ?? 'common.retry'.tr(),
                      onPressed: onRetry,
                      variant: AppGameButtonVariant.cream,
                      size: AppGameButtonSize.medium,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
