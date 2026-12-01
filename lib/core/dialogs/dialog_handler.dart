import 'package:flutter/material.dart';
import 'package:traffic_tangle/generated/colors.gen.dart';

abstract class DialogHandler {
  Future<T?> showNormalDialog<T>({
    required BuildContext context,
    required Widget child,
    bool barrierDismissible = true,
    Color? barrierColor,
  }) {
    return showDialog<T>(
      context: context,
      barrierDismissible: barrierDismissible,
      barrierColor: barrierColor ?? ColorName.colorBlack.withValues(alpha: .5),
      builder: (context) => child,
    );
  }
}
