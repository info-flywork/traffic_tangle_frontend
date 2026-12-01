import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';
import 'package:traffic_tangle/core/snackbar/app_snackbar.dart';
import 'package:traffic_tangle/core/store/entity_store.dart';
import 'package:traffic_tangle/core/store/mutation_queue.dart';
import 'package:traffic_tangle/core/utils/enum/snackbar_type.dart';

/// İlk kareden SONRA (main.dart, AR-37): yerel depo + açık ekran tazeleyici
/// (SyncService) ve bekleyen değişiklik kuyruğu başlar — uygulama kapalıyken
/// bekleyen değişiklikler ilk fırsatta gönderilir.
///
/// [overlayContext]: kalıcı olarak reddedilen değişiklikte "kaydedilemedi"
/// bildirimi için (ör. `rootNavigatorKey.currentContext`).
StreamSubscription<MutationFailure>? startBackgroundServices({
  BuildContext? Function()? overlayContext,
}) {
  final getIt = GetIt.instance;
  if (getIt.isRegistered<EntityStore>()) getIt<EntityStore>();
  if (!getIt.isRegistered<MutationQueue>()) return null;
  final queue = getIt<MutationQueue>()..start();
  return queue.failures.listen((f) {
    final context = overlayContext?.call();
    if (context == null || !context.mounted) return;
    AppSnackbar.show(
      context: context,
      text: 'common.change_not_saved'.tr(),
      type: SnackBarType.failure,
    );
  });
}
