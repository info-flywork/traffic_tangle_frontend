import 'package:flutter/material.dart';
import 'package:traffic_tangle/core/dialogs/dialog_handler.dart';
import 'package:traffic_tangle/core/dialogs/widgets/base_dialog.dart';
import 'package:traffic_tangle/core/dialogs/widgets/level_locked_dialog.dart';
import 'package:traffic_tangle/generated/colors.gen.dart';

/// Projedeki tüm dialog'ların tek giriş noktası.
/// Yeni dialog: `dialogs/widgets/` altına UI yaz -> buraya metod ekle.
final class AppDialogs extends DialogHandler {
  AppDialogs._init();

  static final AppDialogs _instance = AppDialogs._init();
  static AppDialogs get instance => _instance;

  /// Onay/iptal butonlu genel dialog. Metinler çağıran taraftan
  /// `LocaleKeys.x.tr()` ile verilir.
  Future<void> showConfirm(
    BuildContext context, {
    required String title,
    required String confirmText,
    required String cancelText,
    required VoidCallback onConfirm,
    String? message,
  }) async {
    await showNormalDialog<void>(
      context: context,
      child: BaseDialog(
        title: title,
        message: message,
        confirmText: confirmText,
        cancelText: cancelText,
        onConfirm: onConfirm,
      ),
    );
  }

  /// Kilitli bölüm modalı (section_locked). Scrim dokunuşu kapatır.
  Future<void> showLevelLocked(
    BuildContext context, {
    required int lockedLevel,
    required int requiredLevel,
    required VoidCallback onPlay,
  }) async {
    await showNormalDialog<void>(
      context: context,
      barrierColor: ColorName.colorOrange900A75,
      child: LevelLockedDialog(
        lockedLevel: lockedLevel,
        requiredLevel: requiredLevel,
        onPlay: onPlay,
      ),
    );
  }
}
