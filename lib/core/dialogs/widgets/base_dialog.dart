import 'package:traffic_tangle/core/widgets/app_popup.dart';
import 'package:flutter/material.dart';

/// Onay/iptal butonlu genel dialog gövdesi.
class BaseDialog extends StatelessWidget {
  const BaseDialog({
    required this.title,
    required this.confirmText,
    required this.cancelText,
    required this.onConfirm,
    this.message,
    super.key,
  });

  final String title;
  final String? message;
  final String confirmText;
  final String cancelText;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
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
              body: message ?? '',
              art: const Icon(
                Icons.help_rounded,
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
