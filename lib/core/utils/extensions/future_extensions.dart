import 'dart:async';

import 'package:flutter/material.dart';
import 'package:traffic_tangle/core/dialogs/widgets/loading_dialog.dart';

extension FutureLoadingExtension<T> on Future<T> {
  /// Kullanıcının beklediği async işlemlerde loading dialog gösterir.
  /// Yalnızca view veya mixin'den çağrılır.
  ///
  /// Dialog [after] (200 ms) dolmadan iş biterse HİÇ açılmaz — hızlı işlerde
  /// ekran yanıp sönmez (Nielsen: < 1 sn göstergeye gerek yok). Ek bekleme
  /// yapılmaz: iş bittiği an dialog kapanır.
  Future<T> withLoading(
    BuildContext context, {
    Duration after = const Duration(milliseconds: 200),
  }) async {
    var shown = false;
    final timer = Timer(after, () {
      if (!context.mounted) return;
      shown = true;
      unawaited(
        showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (context) => const PopScope(
            canPop: false,
            child: LoadingDialog(),
          ),
        ),
      );
    });

    try {
      return await this;
    } finally {
      timer.cancel();
      if (shown && context.mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }
    }
  }
}
