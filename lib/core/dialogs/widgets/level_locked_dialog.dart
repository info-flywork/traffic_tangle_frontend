import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:traffic_tangle/core/utils/tr_suffix.dart';
import 'package:traffic_tangle/core/widgets/app_cream_card.dart';
import 'package:traffic_tangle/core/widgets/app_game_button.dart';
import 'package:traffic_tangle/core/widgets/app_icon_circle_button.dart';
import 'package:traffic_tangle/generated/assets.gen.dart';
import 'package:traffic_tangle/generated/locale_keys.g.dart';

/// Kilitli bölüm modalı (section_locked): kilit rozeti, başlık, gövde,
/// "Bölüm N'yi oyna" + "Tamam".
class LevelLockedDialog extends StatelessWidget {
  const LevelLockedDialog({
    required this.lockedLevel,
    required this.requiredLevel,
    required this.onPlay,
    super.key,
  });

  final int lockedLevel;
  final int requiredLevel;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final args = {
      'level': '$lockedLevel',
      'required': '$requiredLevel',
      'required_acc': trAccusative(requiredLevel),
    };
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      // Figma: modal ekran ortasının 10 px üstünde (alt pay 20 px fazla).
      insetPadding: const EdgeInsets.fromLTRB(40, 24, 40, 44),
      child: AppCreamCard(
        width: 350,
        closeButton: AppIconCircleButton(
          icon: Assets.icons.icClose,
          semanticLabel: LocaleKeys.common_close.tr(),
          onTap: () => Navigator.of(context).pop(),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppCardHeader(
              badge: AppCardBadge(child: Assets.icons.icLock.svg(width: 48)),
              title: LocaleKeys.dialogs_level_locked_title.tr(namedArgs: args),
              body: LocaleKeys.dialogs_level_locked_body.tr(namedArgs: args),
            ),
            const SizedBox(height: 16),
            AppGameButton(
              label: LocaleKeys.dialogs_level_locked_play.tr(namedArgs: args),
              icon: Assets.icons.icAsset3,
              onPressed: () {
                Navigator.of(context).pop();
                onPlay();
              },
            ),
            const SizedBox(height: 16),
            AppGameButton(
              label: LocaleKeys.dialogs_level_locked_ok.tr(),
              variant: AppGameButtonVariant.cream,
              size: AppGameButtonSize.medium,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}
