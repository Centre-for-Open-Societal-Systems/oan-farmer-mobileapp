import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'accessible_tap_target.dart';

/// Empty photo area used when a form asks for pictures.
class AddPhotoWell extends StatelessWidget {
  const AddPhotoWell({
    super.key,
    required this.label,
    this.onTap,
    this.background = AppColors.greenBackground,
    this.radius = 12,
    this.dashed = false,
    this.image,
    this.onClear,
    this.clearLabel,
  });

  final String label;
  final VoidCallback? onTap;
  final Color background;
  final double radius;
  final bool dashed;
  final Uint8List? image;
  final VoidCallback? onClear;
  final String? clearLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: onTap != null,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: CustomPaint(
          foregroundPainter: dashed
              ? _DashedRRectPainter(
                  color: AppColors.buttonBorder,
                  radius: radius,
                )
              : null,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.all(Radius.circular(radius)),
            ),
            child: SizedBox(
              width: double.infinity,
              height: 120,
              child: image == null
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        const Icon(
                          Icons.photo_camera_outlined,
                          color: AppColors.body,
                          size: 28,
                        ),
                        const SizedBox(height: 8),
                        Text(label, style: AppText.listSubtitle),
                      ],
                    )
                  : Stack(
                      fit: StackFit.expand,
                      children: <Widget>[
                        ClipRRect(
                          borderRadius: BorderRadius.all(
                            Radius.circular(radius),
                          ),
                          child: Image.memory(image!, fit: BoxFit.cover),
                        ),
                        if (onClear != null && clearLabel != null)
                          Align(
                            alignment: Alignment.topRight,
                            child: AccessibleTapTarget(
                              onTap: onClear,
                              semanticLabel: clearLabel!,
                              child: const DecoratedBox(
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  shape: BoxShape.circle,
                                ),
                                child: Padding(
                                  padding: EdgeInsets.all(4),
                                  child: Icon(
                                    Icons.close,
                                    size: 18,
                                    color: AppColors.textPrimary,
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

class _DashedRRectPainter extends CustomPainter {
  const _DashedRRectPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final Path path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          Radius.circular(radius),
        ).deflate(0.8),
      );
    final Paint paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final double end = (distance + 6).clamp(0, metric.length).toDouble();
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += 10;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedRRectPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.radius != radius;
  }
}
