import 'package:flutter/material.dart';

import '../constants/app_images.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../theme/app_theme.dart';

/// Green weather summary. One gradient layer, no shadow.
class WeatherCard extends StatelessWidget {
  const WeatherCard({
    super.key,
    required this.city,
    required this.temperature,
    required this.condition,
    required this.humidity,
    required this.rain,
    this.onTap,
  });

  final String city;
  final String temperature;
  final String condition;
  final String humidity;
  final String rain;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: onTap != null,
      label: city,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: RepaintBoundary(
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: AppColors.greenSurfaceGradient,
              borderRadius: BorderRadius.all(Radius.circular(22)),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: AppColors.weatherCardShadow,
                  offset: Offset(0, 14),
                  blurRadius: 30,
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                const Icon(
                                  Icons.location_on,
                                  color: AppColors.onFilled,
                                  size: 18,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    city,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppText.onGreen.copyWith(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            _Temperature(value: temperature),
                            const SizedBox(height: 4),
                            Text(
                              condition,
                              style: AppText.onGreen.copyWith(
                                fontSize: 18,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Image.asset(
                        AppImages.sunBehindCloud,
                        width: 72,
                        height: 72,
                        fit: BoxFit.contain,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: const Color(0x33FFFFFF),
                      borderRadius: const BorderRadius.all(Radius.circular(14)),
                      border: Border.all(color: const Color(0x66FFFFFF)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Center(
                        child: Text(
                          '$humidity    $rain',
                          style: AppText.onGreen.copyWith(
                            fontSize: 14,
                            fontWeight: AppTheme.regular,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Temperature extends StatelessWidget {
  const _Temperature({required this.value});

  final String value;

  @override
  Widget build(BuildContext context) {
    final int split = value.indexOf('°');
    final String number = split < 0 ? value : value.substring(0, split);
    final String unit = split < 0 ? '' : value.substring(split);
    return Text.rich(
      TextSpan(
        children: <InlineSpan>[
          TextSpan(
            text: number,
            style: AppText.onGreen.copyWith(
              fontSize: 48,
              fontWeight: FontWeight.w500,
              height: 1,
            ),
          ),
          if (unit.isNotEmpty)
            TextSpan(
              text: unit,
              style: AppText.onGreen.copyWith(
                color: const Color(0xFFE2B45E),
                fontSize: 22,
                fontWeight: FontWeight.w500,
                height: 1,
              ),
            ),
        ],
      ),
    );
  }
}
