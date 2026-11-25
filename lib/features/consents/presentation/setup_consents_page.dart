import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_images.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/light_app_bar.dart';
import '../../../core/widgets/menu_row.dart';
import '../../../core/widgets/status_pill.dart';
import '../application/consent_grants.dart';
import '../data/consent_catalog.dart';

class SetupConsentsPage extends ConsumerWidget {
  const SetupConsentsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ConsentGrantState grants = ref.watch(consentGrantsProvider);
    return Scaffold(
      backgroundColor: pageBackground(context),
      body: Column(
        children: <Widget>[
          LightAppBar(title: l10n.setupConsentsTitle),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: <Widget>[
                Text(
                  l10n.chooseWhatToShare,
                  style: AppText.pageTitle.copyWith(fontSize: 26, height: 1.2),
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.chooseWhatBody,
                  style: AppText.listSubtitle.copyWith(
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                for (final ConsentCategory category
                    in consentCategories) ...<Widget>[
                  MenuRow(
                    icon: category.icon,
                    image: _categoryImage(category.id),
                    iconBackground: AppColors.serviceOption,
                    circularIcon: true,
                    radius: 22,
                    label: consentCategoryTitle(l10n, category.id),
                    subtitle: consentCategorySubtitle(l10n, category.id),
                    showChevron: false,
                    trailing: Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: StatusPill(
                        label: grants.category(category.id)
                            ? l10n.consentOn
                            : l10n.consentOff,
                        background: grants.category(category.id)
                            ? AppColors.serviceOption
                            : AppColors.statusFill,
                        foreground: grants.category(category.id)
                            ? AppColors.greenText
                            : AppColors.body,
                      ),
                    ),
                    onTap: () {
                      ref
                          .read(consentGrantsProvider.notifier)
                          .setCategory(
                            category.id,
                            !grants.category(category.id),
                          );
                    },
                  ),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: 8),
                AppButton(
                  label: l10n.continueAction,
                  radius: 28,
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String? _categoryImage(String id) {
  return switch (id) {
    'credit' => AppImages.moneyBag,
    'market' => AppImages.sheafOfRice,
    'sms' => AppImages.speechBalloon,
    _ => null,
  };
}
