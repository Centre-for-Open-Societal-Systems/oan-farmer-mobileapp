import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';

/// White action row used on More and other lists.
class MenuRow extends StatelessWidget {
  const MenuRow({
    super.key,
    required this.icon,
    required this.label,
    this.image,
    this.iconBackground,
    this.circularIcon = false,
    this.radius = 12,
    this.subtitle,
    this.trailing,
    this.showChevron = true,
    this.subtitleMaxLines = 2,
    this.labelMaxLines = 1,
    this.onTap,
  });

  final IconData icon;
  final String? image;
  final Color? iconBackground;
  final bool circularIcon;
  final double radius;
  final String label;
  final String? subtitle;
  final Widget? trailing;
  final bool showChevron;
  final int subtitleMaxLines;
  final int labelMaxLines;
  final VoidCallback? onTap;

  static const double iconBox = 40;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppTone.card,
            borderRadius: BorderRadius.all(Radius.circular(radius)),
            boxShadow: AppColors.cardShadows,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              child: Row(
                children: <Widget>[
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: iconBackground ?? AppColors.greenBackground,
                      shape: circularIcon
                          ? BoxShape.circle
                          : BoxShape.rectangle,
                      borderRadius: circularIcon
                          ? null
                          : const BorderRadius.all(Radius.circular(12)),
                    ),
                    child: SizedBox(
                      width: iconBox,
                      height: iconBox,
                      child: image == null
                          ? Icon(icon, color: AppColors.toggleOnEnd, size: 22)
                          : Padding(
                              padding: const EdgeInsets.all(8),
                              child: Image.asset(image!, fit: BoxFit.contain),
                            ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          label,
                          maxLines: labelMaxLines,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.listTitle,
                        ),
                        if (subtitle != null) ...<Widget>[
                          const SizedBox(height: 2),
                          Text(
                            subtitle!,
                            maxLines: subtitleMaxLines,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.listSubtitle,
                          ),
                        ],
                      ],
                    ),
                  ),
                  ?trailing,
                  if (showChevron)
                    Icon(Icons.chevron_right, color: AppTone.muted, size: 22),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
