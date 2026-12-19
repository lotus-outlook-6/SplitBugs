import 'package:flutter/material.dart';

/// Adaptive sizing, typography, and spacing helpers for small/budget Android
/// screens (`< 360dp` width or `< 700dp` height) while leaving standard phones
/// (`>= 360dp`) and desktop layouts untouched.
class UiScale {
  UiScale._();

  static bool isCompactWidth(BuildContext context) =>
      MediaQuery.sizeOf(context).width < 360.0;

  static bool isShortHeight(BuildContext context) =>
      MediaQuery.sizeOf(context).height < 700.0;

  static double widthFactor(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width >= 360.0) return 1.0;
    return (width / 375.0).clamp(0.84, 0.96);
  }

  static double heightFactor(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height;
    if (height >= 700.0) return 1.0;
    return (height / 760.0).clamp(0.84, 0.96);
  }

  static double font(BuildContext context, double base) =>
      base * widthFactor(context);

  static double space(BuildContext context, double base) {
    final wf = widthFactor(context);
    final hf = heightFactor(context);
    if (wf >= 1.0 && hf >= 1.0) return base;
    return base * ((wf + hf) * 0.5);
  }

  static double hPadding(
    BuildContext context, {
    double wide = 24.0,
    double medium = 18.0,
    double compact = 14.0,
  }) {
    final w = MediaQuery.sizeOf(context).width;
    if (w < 360.0) return compact;
    if (w < 600.0) return medium;
    return wide;
  }
}
