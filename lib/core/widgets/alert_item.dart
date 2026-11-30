import 'package:flutter/material.dart';

import '../constants/app_images.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../../features/weather/data/weather_models.dart';
import 'severity_badge.dart';

class AlertItem extends StatelessWidget {
  const AlertItem({
    super.key,
    required this.alert,
    required this.severityLabel,
  });

  final WeatherAlert alert;
  final String severityLabel;

  @override
  Widget build(BuildContext context) {
    final String? image = _image(alert.icon);
    return DecoratedBox(
      decoration: BoxDecoration(
        boxShadow: AppColors.cardShadows,
        color: AppTone.card,
        borderRadius: const BorderRadius.all(Radius.circular(12)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Row(
          children: <Widget>[
            DecoratedBox(
              decoration: BoxDecoration(
                color: AppTone.isDark
                    ? const Color(0xFF1C1C1C)
                    : const Color(0xFFF4F1E8),
                shape: BoxShape.circle,
              ),
              child: SizedBox.square(
                dimension: 44,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: image == null
                      ? Icon(
                          _icon(alert.icon),
                          color: AppColors.primary,
                          size: 22,
                        )
                      : Image.asset(image, fit: BoxFit.contain),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    alert.title,
                    style: AppText.listTitle.copyWith(fontSize: 16),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    alert.subtitle,
                    style: AppText.listSubtitle.copyWith(fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            SeverityBadge(severity: alert.severity, label: severityLabel),
          ],
        ),
      ),
    );
  }
}

String? _image(String name) {
  switch (name) {
    case 'rain':
      return AppImages.cloudWithRain;
    case 'frost':
      return AppImages.sunBehindCloud;
    case 'heat':
      return AppImages.sun;
    default:
      return null;
  }
}

IconData _icon(String name) {
  switch (name) {
    case 'bell':
      return Icons.notifications_none_outlined;
    case 'rain':
    case 'frost':
      return Icons.water_drop_outlined;
    case 'heat':
      return Icons.wb_sunny_outlined;
    default:
      return Icons.cloud_outlined;
  }
}
