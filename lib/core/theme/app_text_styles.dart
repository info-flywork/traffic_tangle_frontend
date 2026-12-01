import 'package:flutter/material.dart';
import 'package:traffic_tangle/generated/fonts.gen.dart';

/// Tipografi token'ları — üretildi: tools/apply_tokens.py
/// Renk verilmez; widget tarafında `.copyWith(color: ColorName.x)`.
abstract final class AppTextStyles {
  static const TextStyle headingLarge = TextStyle(
    fontFamily: FontFamily.baloo2,
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 1.25,
  );

  static const TextStyle headingMedium = TextStyle(
    fontFamily: FontFamily.baloo2,
    fontSize: 22,
    fontWeight: FontWeight.w600,
    height: 1.3,
  );

  static const TextStyle titleMedium = TextStyle(
    fontFamily: FontFamily.baloo2,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.4,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontFamily: FontFamily.baloo2,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.45,
  );

  static const TextStyle labelLarge = TextStyle(
    fontFamily: FontFamily.baloo2,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.2,
  );

  static const TextStyle body15Bold = TextStyle(
    fontFamily: FontFamily.baloo2,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    height: 1.3333,
  );

  static const TextStyle body17SemiBold = TextStyle(
    fontFamily: FontFamily.baloo2,
    fontSize: 17,
    fontWeight: FontWeight.w600,
    height: 1.4118,
  );

  static const TextStyle caption13SemiBold = TextStyle(
    fontFamily: FontFamily.baloo2,
    fontSize: 13,
    fontWeight: FontWeight.w600,
    height: 1.3846,
  );

  static const TextStyle display28ExtraBold = TextStyle(
    fontFamily: FontFamily.baloo2,
    fontSize: 28,
    fontWeight: FontWeight.w800,
    height: 1.2143,
  );

  static const TextStyle title22ExtraBold = TextStyle(
    fontFamily: FontFamily.baloo2,
    fontSize: 22,
    fontWeight: FontWeight.w800,
    height: 1.2727,
  );

  static const TextStyle title24ExtraBold = TextStyle(
    fontFamily: FontFamily.baloo2,
    fontSize: 24,
    fontWeight: FontWeight.w800,
    height: 1.25,
  );

  static const TextStyle display28ExtraBold2 = TextStyle(
    fontFamily: FontFamily.baloo2,
    fontSize: 28,
    fontWeight: FontWeight.w800,
    height: 1.1429,
  );

  static const TextStyle display46ExtraBold = TextStyle(
    fontFamily: FontFamily.baloo2,
    fontSize: 46,
    fontWeight: FontWeight.w800,
    height: 1.087,
    letterSpacing: 0.92,
  );

  static const TextStyle body15ExtraBold = TextStyle(
    fontFamily: FontFamily.baloo2,
    fontSize: 15,
    fontWeight: FontWeight.w800,
    height: 1.05,
  );

  static const TextStyle body16ExtraBold = TextStyle(
    fontFamily: FontFamily.baloo2,
    fontSize: 16,
    fontWeight: FontWeight.w800,
    height: 1.05,
  );

  static const TextStyle display40ExtraBold = TextStyle(
    fontFamily: FontFamily.baloo2,
    fontSize: 40,
    fontWeight: FontWeight.w800,
    height: 1.1,
  );

  static const TextStyle title18ExtraBold = TextStyle(
    fontFamily: FontFamily.baloo2,
    fontSize: 18,
    fontWeight: FontWeight.w800,
    height: 1.3333,
  );

  static const TextStyle caption135Bold = TextStyle(
    fontFamily: FontFamily.baloo2,
    fontSize: 13.5,
    fontWeight: FontWeight.w700,
    height: 1.6022,
  );

  static const TextStyle display64Regular = TextStyle(
    fontFamily: FontFamily.calSans,
    fontSize: 64,
    fontWeight: FontWeight.w400,
    height: 0.8125,
    letterSpacing: -3.2,
  );

  static const TextStyle title22ExtraBold2 = TextStyle(
    fontFamily: FontFamily.baloo2,
    fontSize: 22,
    fontWeight: FontWeight.w800,
    height: 1.6018,
  );
}
