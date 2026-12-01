import 'package:flutter/material.dart';
import 'package:traffic_tangle/core/theme/app_text_styles.dart';
import 'package:traffic_tangle/generated/colors.gen.dart';

abstract final class AppTheme {
  static ThemeData get lightTheme => ThemeData(
    scaffoldBackgroundColor: ColorName.colorBackground,
    colorScheme: const ColorScheme(
      brightness: Brightness.light,
      primary: ColorName.colorPrimary,
      onPrimary: ColorName.colorOnPrimary,
      secondary: ColorName.colorSecondary,
      onSecondary: ColorName.colorWhite,
      surface: ColorName.colorSurface,
      onSurface: ColorName.colorTextPrimary,
      onSurfaceVariant: ColorName.colorTextSecondary,
      outline: ColorName.colorBorder,
      error: ColorName.colorErrorRed,
      onError: ColorName.colorWhite,
    ),
    textTheme:
        const TextTheme(
          headlineLarge: AppTextStyles.headingLarge,
          headlineMedium: AppTextStyles.headingMedium,
          titleMedium: AppTextStyles.titleMedium,
          bodyMedium: AppTextStyles.bodyMedium,
          labelLarge: AppTextStyles.labelLarge,
        ).apply(
          bodyColor: ColorName.colorTextPrimary,
          displayColor: ColorName.colorTextPrimary,
        ),
    dividerColor: ColorName.colorBorder,
    appBarTheme: AppBarTheme(
      backgroundColor: ColorName.colorSurface,
      foregroundColor: ColorName.colorTextPrimary,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: AppTextStyles.titleMedium.copyWith(
        color: ColorName.colorTextPrimary,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: ColorName.colorSurface,
      indicatorColor: ColorName.colorPrimary.withValues(alpha: .12),
      surfaceTintColor: Colors.transparent,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? ColorName.colorPrimary
              : ColorName.colorTextSecondary,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => AppTextStyles.bodyMedium.copyWith(
          color: states.contains(WidgetState.selected)
              ? ColorName.colorPrimary
              : ColorName.colorTextSecondary,
        ),
      ),
    ),
  );
}
