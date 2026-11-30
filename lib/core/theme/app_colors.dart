import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Solid WCAG 2.1 AA pairs. No alpha blending and no runtime mixes.
abstract final class AppColors {
  static const Color surface = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF1B2A1F);
  static const Color textSecondary = Color(0xFF1F2937);
  static const Color hint = Color(0xFF374151);
  static const Color primary = Color(0xFF1E7A3C);

  /// Green copy: links, status labels, and other green text.
  static const Color greenText = Color(0xFF1F5E3B);
  static const Color primaryPressed = Color(0xFF052E16);
  static const Color greenBackground = Color(0xFFF4F5F0);
  static const Color serviceBackground = Color(0xFFE3EBE2);

  /// Home service icon tile.
  static const Color serviceOption = Color(0xFFE4F0D6);
  static const Color body = Color(0xFF6E7A70);
  static const Color toggleOff = Color(0xFFCBD5E1);
  static const Color toggleOnStart = Color(0xFF388F4D);
  static const Color toggleOnEnd = Color(0xFF17592E);

  /// On-state track. Two solid stops, lighter at the top.
  static const LinearGradient toggleOnGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: <Color>[toggleOnStart, toggleOnEnd],
  );

  /// Home weather card. Green at the top left, gold at the bottom right.
  static const LinearGradient greenSurfaceGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[Color(0xFF2F7A4C), Color(0xFF6FA85A), Color(0xFFE2B45E)],
    stops: <double>[0, 0.55, 1],
  );

  /// Drop shadow under the home weather card. #2F7A4C at 28%.
  static const Color weatherCardShadow = Color(0x472F7A4C);

  /// Card and list-tile shadow. #1F5E3B at 7% (`#1F5E3B12`).
  static const List<BoxShadow> cardShadows = <BoxShadow>[
    BoxShadow(color: Color(0x121F5E3B), offset: Offset(0, 3), blurRadius: 8),
  ];

  static const Color screenBackground = Color(0xFFF7F3EA);
  static const Color darkPage = Color(0xFF000000);
  static const Color darkCard = Color(0xFF111827);
  static const Color darkInk = Color(0xFFFFFFFF);
  static const Color darkMuted = Color(0xFFE5E7EB);
  static const Color darkPositive = Color(0xFF86EFAC);
  static const Color darkNegative = Color(0xFFFCA5A5);
  static const Color priceDown = Color(0xFFDC2626);
  static const Color buttonFill = Color(0xFF3C7843);
  static const Color buttonPressed = Color(0xFF2A5A32);
  static const Color buttonBorder = Color(0xFFE6E8EA);
  static const Color error = Color(0xFF7F1D1D);
  static const Color errorPressed = Color(0xFF450A0A);
  static const Color onFilled = Color(0xFFFFFFFF);
  static const Color appBar = Color(0xFF111827);
  static const Color disabledFill = Color(0xFFE5E7EB);
  static const Color statusFill = Color(0xFFF3F4F6);
  static const Color border = Color(0xFF111827);
  static const Color warningFill = Color(0xFFFBECCF);
  static const Color warningText = Color(0xFF7C2D12);

  /// Logout and delete. White text on this fill stays above 4.5:1.
  static const Color warningAction = Color(0xFFB45309);
  static const Color warningActionPressed = Color(0xFF7C2D12);
  static const Color highBadgeFill = Color(0xFFFEE2E2);
  static const Color creditFill = Color(0xFFDCFCE7);

  /// Foreground painted on background. Checked by unit tests at 4.5:1.
  static const List<(Color, Color)> contrastPairs = <(Color, Color)>[
    (textPrimary, surface),
    (textSecondary, surface),
    (textPrimary, screenBackground),
    (primary, screenBackground),
    (greenText, surface),
    (greenText, screenBackground),
    (greenText, greenBackground),
    (greenText, creditFill),
    (textPrimary, greenBackground),
    (toggleOnEnd, greenBackground),
    (priceDown, surface),
    (hint, surface),
    (onFilled, primary),
    (onFilled, primaryPressed),
    (onFilled, buttonFill),
    (onFilled, buttonPressed),
    (buttonFill, surface),
    (buttonFill, statusFill),
    (onFilled, error),
    (onFilled, errorPressed),
    (onFilled, appBar),
    (textPrimary, disabledFill),
    (textPrimary, statusFill),
    (warningText, warningFill),
    (warningAction, surface),
    (warningAction, statusFill),
    (onFilled, warningAction),
    (onFilled, warningActionPressed),
    (error, highBadgeFill),
    (primary, creditFill),
    (darkInk, darkPage),
    (darkMuted, darkPage),
    (darkInk, darkCard),
    (darkMuted, darkCard),
    (darkPositive, darkPage),
    (darkPositive, darkCard),
    (darkNegative, darkCard),
  ];
}

/// Screen fill for the active theme. Reading it subscribes the widget to
/// theme changes, so a dark-mode toggle repaints pages that are already open.
Color pageBackground(BuildContext context) {
  // Depend on the theme so an already-open page repaints when dark mode changes.
  Theme.of(context);
  return AppTone.page;
}

/// Light pages are white. Dark pages are black. Set from the app theme
/// before each build so text and cards stay readable on that background.
abstract final class AppTone {
  static Brightness brightness = Brightness.light;

  static bool get isDark => brightness == Brightness.dark;

  static Color get page =>
      isDark ? AppColors.darkPage : AppColors.screenBackground;

  static Color get card => isDark ? AppColors.darkCard : AppColors.surface;

  static Color get ink => isDark ? AppColors.darkInk : AppColors.textPrimary;

  static Color get muted => isDark ? AppColors.darkMuted : AppColors.body;

  static Color get link =>
      isDark ? AppColors.darkPositive : AppColors.greenText;

  static Color get positive =>
      isDark ? AppColors.darkPositive : AppColors.greenText;

  static Color get negative =>
      isDark ? AppColors.darkNegative : AppColors.priceDown;
}

/// Relative luminance contrast, WCAG 2.1.
double contrastRatio(Color foreground, Color background) {
  final double lighter = _luminance(foreground);
  final double darker = _luminance(background);
  final double l1 = lighter > darker ? lighter : darker;
  final double l2 = lighter > darker ? darker : lighter;
  return (l1 + 0.05) / (l2 + 0.05);
}

double _luminance(Color color) {
  final int argb = color.toARGB32();
  final double r = _linearize(((argb >> 16) & 0xFF) / 255);
  final double g = _linearize(((argb >> 8) & 0xFF) / 255);
  final double b = _linearize((argb & 0xFF) / 255);
  return (0.2126 * r) + (0.7152 * g) + (0.0722 * b);
}

double _linearize(double channel) {
  if (channel <= 0.04045) {
    return channel / 12.92;
  }
  return math.pow((channel + 0.055) / 1.055, 2.4).toDouble();
}
