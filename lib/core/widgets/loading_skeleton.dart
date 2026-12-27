import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';

/// White bars and a loading line, used while a page is still reading data.
class LoadingSkeleton extends StatelessWidget {
  const LoadingSkeleton({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      child: Column(
        children: <Widget>[
          const _Bar(height: 56),
          const SizedBox(height: 14),
          const _Bar(height: 148),
          const SizedBox(height: 14),
          const _Bar(height: 72),
          const SizedBox(height: 14),
          const _Bar(height: 72),
          const SizedBox(height: 14),
          const _Bar(height: 72),
          const SizedBox(height: 14),
          const _Bar(height: 72),
          const SizedBox(height: 28),
          Center(child: Text(label, style: AppText.listSubtitle)),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppTone.card,
        borderRadius: const BorderRadius.all(Radius.circular(12)),
      ),
      child: SizedBox(height: height, width: double.infinity),
    );
  }
}
