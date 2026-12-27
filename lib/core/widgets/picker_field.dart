import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../theme/app_theme.dart';

/// Tappable form row that opens a picker. Shares the label style of
/// [AppTextField].
class PickerField extends StatelessWidget {
  const PickerField({
    super.key,
    required this.label,
    required this.hint,
    this.icon,
    this.trailing,
    this.onTap,
    this.value,
    this.fillColor = AppColors.statusFill,
    this.radius = 12,
    this.iconColor = AppColors.body,
  });

  final String label;
  final IconData? icon;
  final IconData? trailing;
  final String hint;
  final String? value;
  final VoidCallback? onTap;
  final Color fillColor;
  final double radius;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    final bool filled = value != null && value!.trim().isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(label.toUpperCase(), style: AppText.meta),
        const SizedBox(height: 8),
        Semantics(
          button: onTap != null,
          label: label,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: fillColor,
                borderRadius: BorderRadius.all(Radius.circular(radius)),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: <Widget>[
                      if (icon != null) ...<Widget>[
                        Icon(icon, color: iconColor, size: 20),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: Text(
                          filled ? value! : hint,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontFamilyFallback: AppTheme.fontFamilyFallback,
                            color: filled
                                ? AppColors.textPrimary
                                : AppColors.hint,
                            fontSize: 16,
                            fontWeight: FontWeight.w400,
                            height: 1.3,
                          ),
                        ),
                      ),
                      if (trailing != null)
                        Icon(trailing, color: AppColors.body, size: 22),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
