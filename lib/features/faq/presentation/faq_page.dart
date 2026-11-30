import 'package:flutter/material.dart';

import '../../../core/constants/app_images.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/menu_row.dart';
import '../../../core/widgets/screen_app_bar.dart';
import 'faq_topic_page.dart';

class FaqPage extends StatelessWidget {
  const FaqPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: pageBackground(context),
      body: Column(
        children: <Widget>[
          ScreenAppBar(
            title: l10n.navFaq,
            spoken: <String>[
              l10n.navFaq,
              l10n.faqSubtitle,
              l10n.cropFaq,
              l10n.livestockFaq,
              l10n.marketplacesFaq,
            ].join('. '),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
              children: <Widget>[
                Center(
                  child: Image.asset(
                    AppImages.questionMark,
                    width: 62,
                    height: 62,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.navFaq,
                  textAlign: TextAlign.center,
                  style: AppText.pageTitle.copyWith(fontSize: 32, height: 1.2),
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.faqSubtitle,
                  textAlign: TextAlign.center,
                  style: AppText.listSubtitle.copyWith(
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 20),
                MenuRow(
                  icon: Icons.help_outline,
                  image: AppImages.questionMark,
                  iconBackground: AppColors.serviceOption,
                  circularIcon: true,
                  radius: 12,
                  label: l10n.cropFaq,
                  subtitle: l10n.cropFaqSubtitle,
                  onTap: () => _openTopic(context, 'crop'),
                ),
                const SizedBox(height: 10),
                MenuRow(
                  icon: Icons.help_outline,
                  image: AppImages.questionMark,
                  iconBackground: AppColors.serviceOption,
                  circularIcon: true,
                  radius: 12,
                  label: l10n.livestockFaq,
                  subtitle: l10n.livestockFaqSubtitle,
                  onTap: () => _openTopic(context, 'livestock'),
                ),
                const SizedBox(height: 10),
                MenuRow(
                  icon: Icons.help_outline,
                  image: AppImages.questionMark,
                  iconBackground: AppColors.serviceOption,
                  circularIcon: true,
                  radius: 12,
                  label: l10n.marketplacesFaq,
                  subtitle: l10n.marketplacesSubtitle,
                  onTap: () => _openTopic(context, 'market'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _openTopic(BuildContext context, String topicId) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => FaqTopicPage(topicId: topicId)),
    );
  }
}
