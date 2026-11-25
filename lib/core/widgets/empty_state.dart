import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';

/// Icon, title, and short line for a list that has nothing to show.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.image,
    this.iconBackground = AppColors.statusFill,
    this.iconColor = AppColors.body,
  });

  final IconData icon;
  final String? image;
  final Color iconBackground;
  final Color iconColor;
  final String title;
  final String message;

  static const double iconCircle = 80;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        DecoratedBox(
          decoration: BoxDecoration(
            color: iconBackground,
            shape: BoxShape.circle,
          ),
          child: SizedBox.square(
            dimension: iconCircle,
            child: image == null
                ? Icon(icon, color: iconColor, size: 32)
                : Padding(
                    padding: const EdgeInsets.all(18),
                    child: Image.asset(image!, fit: BoxFit.contain),
                  ),
          ),
        ),
        const SizedBox(height: 16),
        Text(title, textAlign: TextAlign.center, style: AppText.welcome),
        const SizedBox(height: 8),
        Text(
          message,
          textAlign: TextAlign.center,
          style: AppText.listSubtitle.copyWith(fontSize: 14, height: 1.4),
        ),
      ],
    );
  }
}
