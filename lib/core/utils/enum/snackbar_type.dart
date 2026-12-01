import 'package:flutter/material.dart';
import 'package:traffic_tangle/generated/colors.gen.dart';

enum SnackBarType {
  success(
    color: ColorName.colorSuccessGreen,
    icon: Icons.check_circle_outline,
  ),
  failure(color: ColorName.colorErrorRed, icon: Icons.error_outline),
  info(color: ColorName.colorInfoBlue, icon: Icons.info_outline),
  warning(
    color: ColorName.colorWarningOrange,
    icon: Icons.warning_amber_outlined,
  );

  const SnackBarType({required this.color, required this.icon});
  final Color color;
  final IconData icon;
}

enum SnackBarPosition { top, bottom }
