import 'package:traffic_tangle/core/widgets/app_popup.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:traffic_tangle/core/utils/tr_suffix.dart';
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
    final title = LocaleKeys.dialogs_level_locked_title.tr(namedArgs: args);
    final message = LocaleKeys.dialogs_level_locked_body.tr(namedArgs: args);
    final confirmText = LocaleKeys.dialogs_level_locked_play.tr(
      namedArgs: args,
    );
    final cancelText = LocaleKeys.dialogs_level_locked_ok.tr();
    final onConfirm = onPlay;
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16),
      child: CandyCard(
        theme: CandyTheme.pause,
        onClose: () => Navigator.pop(context),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 16,
          children: [
            CandyHeader(
              title: title,
              body: message,
              art: const Icon(
                Icons.lock_rounded,
                size: 85,
                color: Color(0xFFFFDE4F),
                shadows: [
                  Shadow(offset: Offset(0, 5), color: Color(0xFFAE5105)),
                  Shadow(
                    color: Color(0x991B1246),
                    offset: Offset(0, 9),
                    blurRadius: 7,
                  ),
                ],
              ),
            ),
            CandyButton(
              label: confirmText,
              style: AppPopupButtonStyle.game,
              onTap: () {
                Navigator.pop(context);
                onConfirm();
              },
            ),
            CandyButton(
              label: cancelText,
              style: AppPopupButtonStyle.secondary,
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }
}
