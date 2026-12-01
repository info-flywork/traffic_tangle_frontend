import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:traffic_tangle/core/theme/app_motion.dart';
import 'package:traffic_tangle/core/widgets/app_backdrop.dart';
import 'package:traffic_tangle/core/widgets/app_counter_pill.dart';
import 'package:traffic_tangle/core/widgets/app_cream_card.dart';
import 'package:traffic_tangle/core/widgets/app_entrance.dart';
import 'package:traffic_tangle/core/widgets/app_title_pill.dart';

/// Kutlama ekranı iskeleti: arka plan + üst bar (başlık hapı | coin hapı) +
/// krem kart (görsel, başlık, ödül, eylemler). Kart girişi ölçek + belirme.
/// `actionsEnabled` false iken eylemler dokunulmaz ve %60 opaktır.
class AppRewardLayout extends StatelessWidget {
  const AppRewardLayout({
    required this.pillLabel,
    required this.coinBalance,
    required this.title,
    required this.body,
    required this.reward,
    required this.actions,
    this.previousCoinBalance,
    this.image,
    this.actionsEnabled = true,
    this.headerPadding = 40,
    this.cardShiftDown = 0,
    this.onEntranceEnd,
    super.key,
  });

  final String pillLabel;
  final int coinBalance;
  final int? previousCoinBalance;
  final Widget? image;
  final String title;
  final String body;
  final int reward;
  final List<Widget> actions;
  final bool actionsEnabled;

  /// Kart girişi bitince (ekran butonları açmak için).
  final VoidCallback? onEntranceEnd;

  /// Başlık / gövde yatay iç boşluğu (Figma ekranına göre).
  final double headerPadding;

  /// Kartı dikey ortadan aşağı kaydırır (Figma'da ortalı değilse).
  final double cardShiftDown;

  @override
  Widget build(BuildContext context) {
    final top = math.max(54.0, MediaQuery.paddingOf(context).top);
    return AppBackdrop(
      image: AppBackdropImage.celebrate,
      safeArea: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, top, 16, 34),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(child: AppTitlePill(label: pillLabel)),
                const SizedBox(width: 8),
                AppCounterPill(
                  icon: AppCounterIcon.coin,
                  value: '$coinBalance',
                  animateValue: previousCoinBalance != null,
                  animateFrom: previousCoinBalance,
                ),
              ],
            ),
            const Spacer(),
            if (cardShiftDown > 0) SizedBox(height: cardShiftDown * 2),
            AppEntrance(
              index: 0,
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: .92, end: 1),
                duration: AppMotion.of(context, AppMotion.slow),
                curve: AppMotion.emphasized,
                onEnd: onEntranceEnd,
                builder: (context, s, child) =>
                    Transform.scale(scale: s, child: child),
                child: AppCreamCard(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (image != null) ...[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: image,
                        ),
                        const SizedBox(height: 16),
                      ],
                      AppCardHeader(
                        title: title,
                        body: body,
                        horizontalPadding: headerPadding,
                      ),
                      const SizedBox(height: 16),
                      AppCounterPill(
                        icon: AppCounterIcon.coin,
                        value: '+$reward',
                      ),
                      const SizedBox(height: 16),
                      AnimatedOpacity(
                        opacity: actionsEnabled ? 1 : .6,
                        duration: AppMotion.of(context, AppMotion.fast),
                        child: IgnorePointer(
                          ignoring: !actionsEnabled,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (var i = 0; i < actions.length; i++) ...[
                                if (i > 0) const SizedBox(height: 14),
                                actions[i],
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const Spacer(),
          ],
        ),
      ),
    );
  }
}
