import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../about/presentation/about_page.dart';
import '../../assistant/presentation/assistant_page.dart';
import '../../consents/presentation/consents_home_page.dart';
import '../../grievances/presentation/grievances_home_page.dart';
import '../../notifications/presentation/notifications_page.dart';
import '../../../core/constants/app_images.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../profile/application/farmer_profile.dart';
import '../../profile/application/remote_profile.dart';
import '../../../core/prompts/app_prompts.dart';
import '../../profile/presentation/profile_page.dart';
import '../../settings/presentation/settings_page.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/menu_row.dart';
import '../../../core/widgets/profile_summary_card.dart';

/// Account and app links, opened from the header profile icon.
class MorePage extends ConsumerWidget {
  const MorePage({super.key});

  void _open(BuildContext context, String id) {
    final Widget? page = switch (id) {
      'assistant' => const AssistantPage(),
      'profile' => const FarmerProfilePage(),
      'consents' => const ConsentsHomePage(),
      'grievances' => const GrievancesHomePage(),
      'settings' => const SettingsPage(),
      'about' => const AboutPage(),
      _ => null,
    };
    if (page == null) {
      return;
    }
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final FarmerProfile profile =
        ref.watch(farmerProfileProvider).value ?? FarmerProfile.defaults;
    final FarmerProfile shown = profile.resolved(l10n);
    final String remoteName =
        ref.watch(remoteProfileProvider).value?.profile?.fullName.trim() ?? '';
    final String summaryName = remoteName.isNotEmpty ? remoteName : shown.name;
    final String country = l10n.brandTitle.split(' ').first;
    final List<({String id, IconData icon, String? image, String label})>
    items = <({String id, IconData icon, String? image, String label})>[
      (
        id: 'assistant',
        icon: Icons.chat_bubble_outline,
        image: AppImages.speechBalloon,
        label: l10n.askAnaia,
      ),
      (
        id: 'profile',
        icon: Icons.person_outline,
        image: null,
        label: l10n.myProfile,
      ),
      (
        id: 'consents',
        icon: Icons.shield_outlined,
        image: null,
        label: l10n.dataConsents,
      ),
      (
        id: 'grievances',
        icon: Icons.campaign_outlined,
        image: AppImages.megaphone,
        label: l10n.grievances,
      ),
      (
        id: 'settings',
        icon: Icons.settings_outlined,
        image: AppImages.gear,
        label: l10n.settings,
      ),
      (id: 'about', icon: Icons.info_outline, image: null, label: l10n.about),
    ];

    return Scaffold(
      backgroundColor: pageBackground(context),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 4, 0),
              child: Row(
                children: <Widget>[
                  Image.asset(AppImages.logo, height: 36),
                  const SizedBox(width: 10),
                  Text(country, style: AppText.section.copyWith(fontSize: 18)),
                  const Spacer(),
                  IconButton(
                    tooltip: l10n.notifications,
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const NotificationsPage(),
                        ),
                      );
                    },
                    icon: Icon(
                      Icons.notifications_none_rounded,
                      color: AppTone.ink,
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.myProfile,
                    onPressed: () => _open(context, 'profile'),
                    icon: Icon(Icons.person_outline, color: AppTone.ink),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                children: <Widget>[
                  Text(
                    l10n.navMore,
                    style: AppText.pageTitle.copyWith(
                      fontSize: 32,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ProfileSummaryCard(
                    name: summaryName,
                    location: shown.location,
                  ),
                  const SizedBox(height: 16),
                  for (final ({
                        String id,
                        IconData icon,
                        String? image,
                        String label,
                      })
                      item
                      in items) ...<Widget>[
                    MenuRow(
                      icon: item.icon,
                      image: item.image,
                      iconBackground: AppColors.serviceOption,
                      label: item.label,
                      onTap: () => _open(context, item.id),
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              child: _LogOutButton(
                label: l10n.logOut,
                onPressed: () => AppPrompts.logout(context, ref),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LogOutButton extends StatelessWidget {
  const _LogOutButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: const Color(0x00000000),
        child: InkWell(
          onTap: onPressed,
          borderRadius: const BorderRadius.all(Radius.circular(12)),
          child: Ink(
            height: 48,
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.all(Radius.circular(12)),
              border: Border.all(
                color: AppTone.isDark
                    ? const Color(0xFF3A3A3A)
                    : const Color(0xFFD5DDD6),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontFamilyFallback: AppTheme.fontFamilyFallback,
                    color: AppTone.link,
                    fontSize: 16,
                    fontWeight: AppTheme.semiBold,
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.logout, color: AppTone.link, size: 18),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
