import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Full-width action button used across the app.
///
/// [AppButton] is the green fill with white text. [AppButton.secondary] is the
/// white button with a light border and green text. Stack them with
/// [AppButton.gap] between.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.leading,
    this.trailing,
    this.radius = 12,
  }) : variant = AppButtonVariant.primary;

  const AppButton.secondary({
    super.key,
    required this.label,
    required this.onPressed,
    this.leading,
    this.trailing,
    this.radius = 12,
  }) : variant = AppButtonVariant.secondary;

  /// Outlined rust action for account steps such as log out.
  const AppButton.warning({
    super.key,
    required this.label,
    required this.onPressed,
    this.leading,
    this.trailing,
    this.radius = 12,
  }) : variant = AppButtonVariant.warning;

  /// Filled rust action for a destructive confirmation.
  const AppButton.warningFilled({
    super.key,
    required this.label,
    required this.onPressed,
    this.leading,
    this.trailing,
    this.radius = 12,
  }) : variant = AppButtonVariant.warningFilled;

  final String label;
  final VoidCallback? onPressed;
  final IconData? leading;
  final IconData? trailing;
  final double radius;
  final AppButtonVariant variant;

  static const double height = 48;
  static const double gap = 16;

  @override
  Widget build(BuildContext context) {
    final bool primary = variant == AppButtonVariant.primary;
    final bool warningFilled = variant == AppButtonVariant.warningFilled;
    final bool warning = variant == AppButtonVariant.warning || warningFilled;
    return FilledButton(
      onPressed: onPressed,
      style: ButtonStyle(
        elevation: const WidgetStatePropertyAll<double>(0),
        shadowColor: const WidgetStatePropertyAll<Color>(Color(0x00000000)),
        overlayColor: const WidgetStatePropertyAll<Color>(Color(0x00000000)),
        splashFactory: NoSplash.splashFactory,
        minimumSize: const WidgetStatePropertyAll<Size>(
          Size(double.infinity, height),
        ),
        maximumSize: const WidgetStatePropertyAll<Size>(
          Size(double.infinity, height),
        ),
        tapTargetSize: MaterialTapTargetSize.padded,
        padding: const WidgetStatePropertyAll<EdgeInsetsGeometry>(
          EdgeInsets.symmetric(horizontal: 16),
        ),
        textStyle: const WidgetStatePropertyAll<TextStyle>(
          TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontFamilyFallback: AppTheme.fontFamilyFallback,
            fontSize: 16,
            fontWeight: AppTheme.semiBold,
            height: 1.2,
          ),
        ),
        shape: WidgetStatePropertyAll<OutlinedBorder>(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radius),
            side: primary || warningFilled
                ? BorderSide.none
                : BorderSide(
                    color: warning
                        ? AppColors.warningAction
                        : AppColors.buttonBorder,
                  ),
          ),
        ),
        backgroundColor: WidgetStateProperty.resolveWith((
          Set<WidgetState> states,
        ) {
          if (states.contains(WidgetState.disabled)) {
            return AppColors.disabledFill;
          }
          if (states.contains(WidgetState.pressed)) {
            if (warningFilled) {
              return AppColors.warningActionPressed;
            }
            if (primary) {
              return AppColors.buttonPressed;
            }
            return AppColors.statusFill;
          }
          if (warningFilled) {
            return AppColors.warningAction;
          }
          return primary ? AppColors.buttonFill : AppColors.surface;
        }),
        foregroundColor: WidgetStateProperty.resolveWith((
          Set<WidgetState> states,
        ) {
          if (states.contains(WidgetState.disabled)) {
            return AppColors.textPrimary;
          }
          if (warningFilled) {
            return AppColors.onFilled;
          }
          if (warning) {
            return AppColors.warningAction;
          }
          return primary ? AppColors.onFilled : AppColors.buttonFill;
        }),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (leading != null) ...<Widget>[
            Icon(leading, size: 20),
            const SizedBox(width: 8),
          ],
          Flexible(child: Text(label, textAlign: TextAlign.center)),
          if (trailing != null) ...<Widget>[
            const SizedBox(width: 8),
            Icon(trailing, size: 20),
          ],
        ],
      ),
    );
  }
}

enum AppButtonVariant { primary, secondary, warning, warningFilled }
