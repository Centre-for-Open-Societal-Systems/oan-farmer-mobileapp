import 'package:flutter/material.dart';

import '../constants/app_images.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../theme/app_theme.dart';
import '../../features/weather/data/weather_code.dart';
import '../../features/weather/data/weather_models.dart';

class ForecastRow extends StatelessWidget {
  const ForecastRow({super.key, required this.day});

  final DailyForecast day;

  @override
  Widget build(BuildContext context) {
    final WeatherVisual visual = mapWeatherCode(day.weatherCode);
    final String? image = _forecastImage(day.weatherCode);
    return DecoratedBox(
      decoration: BoxDecoration(
        boxShadow: AppColors.cardShadows,
        color: AppTone.card,
        borderRadius: const BorderRadius.all(Radius.circular(12)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
                      ? Icon(visual.icon, color: AppColors.primary, size: 22)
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
                    day.dayName,
                    style: AppText.listTitle.copyWith(fontSize: 16),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    visual.label,
                    style: AppText.listSubtitle.copyWith(fontSize: 13),
                  ),
                ],
              ),
            ),
            Text(
              '${_degree(day.maxC)} / ${_degree(day.minC)}',
              style: AppText.listTitle.copyWith(
                fontSize: 15,
                fontWeight: AppTheme.medium,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _degree(int? value) => value == null ? '—' : '$value°';

String? _forecastImage(int? code) {
  if (code == null) {
    return null;
  }
  if (code <= 2) {
    return AppImages.sun;
  }
  if (code == 3 || code == 45 || code == 48) {
    return AppImages.sunBehindCloud;
  }
  if ((code >= 51 && code <= 82) || (code >= 95 && code <= 99)) {
    return AppImages.cloudWithRain;
  }
  return null;
}
