import 'package:flutter/material.dart';
import 'package:traffic_tangle/generated/colors.gen.dart';

abstract class BottomSheetHandler {
  Future<T?> showCustomBottomSheet<T>({
    required BuildContext context,
    required Widget child,
    bool isScrollControlled = true,
    double heightFactor = 0.6,
  }) {
    // Kök navigator: alt barlı (StatefulShellRoute) ekranlarda sheet alt barın
    // da üstünde açılır, bar görünmez (AR-25).
    return showModalBottomSheet<T>(
      context: context,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      isScrollControlled: isScrollControlled,
      barrierColor: ColorName.colorBlack.withValues(alpha: 0.5),
      builder: (context) => SizedBox(
        height: MediaQuery.sizeOf(context).height * heightFactor,
        child: child,
      ),
    );
  }
}
