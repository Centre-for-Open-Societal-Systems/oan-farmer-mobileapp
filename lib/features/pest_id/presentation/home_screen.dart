import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_images.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/prompts/app_prompts.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/screen_app_bar.dart';
import 'history_screen.dart';

/// Pest ID start. Identify keeps the camera permission flow.
class PestHomeScreen extends ConsumerWidget {
  const PestHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: pageBackground(context),
      body: SafeArea(
        top: false,
        child: Column(
          children: <Widget>[
            ScreenAppBar(
              title: l10n.pestId,
              spoken: <String>[
                l10n.pestId,
                l10n.pestHomeTitle,
                l10n.identifyNewPest,
                l10n.viewPreviousResults,
                l10n.pestQuickTipBody,
              ].join('. '),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 28, 16, 24),
                children: <Widget>[
                  const Center(
                    child: SizedBox.square(
                      dimension: 62,
                      child: Image(
                        image: AssetImage(AppImages.pestId),
                        width: 62,
                        height: 62,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    l10n.pestHomeTitle,
                    textAlign: TextAlign.center,
                    style: AppText.pageTitle.copyWith(
                      fontSize: 26,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    l10n.pestHomeSubtitle,
                    textAlign: TextAlign.center,
                    style: AppText.listSubtitle.copyWith(
                      fontSize: 14,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 24),
                  _IdentifyCard(
                    title: l10n.identifyNewPest,
                    subtitle: l10n.identifyNewPestHint,
                    onTap: () => AppPrompts.camera(context, ref),
                  ),
                  const SizedBox(height: 12),
                  _HistoryCard(
                    title: l10n.viewPreviousResults,
                    subtitle: l10n.viewPreviousHint,
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const PestHistoryScreen(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 28),
                  _QuickTip(
                    title: l10n.pestQuickTipTitle,
                    body: l10n.pestQuickTipBody,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IdentifyCard extends StatelessWidget {
  const _IdentifyCard({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: title,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            boxShadow: AppColors.cardShadows,
            color: AppColors.buttonFill,
            borderRadius: BorderRadius.all(Radius.circular(12)),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 14, 10),
            child: Row(
              children: <Widget>[
                const DecoratedBox(
                  decoration: BoxDecoration(
                    color: Color(0xFF2F7A4C),
                    shape: BoxShape.circle,
                  ),
                  child: SizedBox.square(
                    dimension: 44,
                    child: Icon(
                      Icons.photo_camera_outlined,
                      color: AppColors.onFilled,
                      size: 22,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        title,
                        style: AppText.listTitle.copyWith(
                          color: AppColors.onFilled,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: AppText.listSubtitle.copyWith(
                          color: AppColors.onFilled,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.onFilled),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: title,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            boxShadow: AppColors.cardShadows,
            color: AppTone.card,
            borderRadius: const BorderRadius.all(Radius.circular(12)),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 14, 10),
            child: Row(
              children: <Widget>[
                const DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.serviceOption,
                    shape: BoxShape.circle,
                  ),
                  child: SizedBox.square(
                    dimension: 44,
                    child: Icon(
                      Icons.access_time,
                      color: AppColors.greenText,
                      size: 22,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(title, style: AppText.listTitle),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: AppText.listSubtitle.copyWith(fontSize: 12),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: AppTone.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickTip extends StatelessWidget {
  const _QuickTip({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.serviceOption,
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              title,
              style: AppText.listTitle.copyWith(color: AppColors.greenText),
            ),
            const SizedBox(height: 6),
            Text(
              body,
              style: AppText.listSubtitle.copyWith(
                color: AppColors.greenText,
                fontSize: 14,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
