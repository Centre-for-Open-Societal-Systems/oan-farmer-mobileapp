import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_images.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/notice_banner.dart';
import '../../../core/widgets/screen_app_bar.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/status_pill.dart';
import '../application/consent_grants.dart';
import '../application/consent_list.dart';
import '../data/consent_catalog.dart';
import '../data/consent_list_api.dart';
import 'consent_manager_page.dart';
import 'revoke_access_page.dart';

class ConsentsHomePage extends ConsumerWidget {
  const ConsentsHomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ConsentGrantState grants = ref.watch(consentGrantsProvider);
    final List<ListedConsent> remote = ref.watch(consentListProvider);
    final Set<String> shown = <String>{
      for (final ConsentOrg org in consentOrgs)
        consentOrgName(l10n, org.id).trim().toLowerCase(),
    };
    return Scaffold(
      backgroundColor: pageBackground(context),
      body: Column(
        children: <Widget>[
          ScreenAppBar(
            title: l10n.dataConsents,
            spoken: <String>[
              l10n.dataConsents,
              l10n.consentHeroTitle,
              l10n.consentHeroBody,
              l10n.consentWaiting,
              l10n.consentYours,
            ].join('. '),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              children: <Widget>[
                Center(
                  child: Image.asset(
                    AppImages.lockedWithKey,
                    width: 62,
                    height: 62,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.consentHeroTitle,
                  textAlign: TextAlign.center,
                  style: AppText.pageTitle.copyWith(fontSize: 26, height: 1.2),
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.consentHeroBody,
                  textAlign: TextAlign.center,
                  style: AppText.listSubtitle.copyWith(
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 20),
                SectionHeader(title: l10n.consentWaiting),
                const SizedBox(height: 8),
                for (final ConsentOrg org in consentOrgs) ...<Widget>[
                  _OrgCard(
                    icon: org.icon,
                    image: _orgImage(org.id),
                    title: consentOrgName(l10n, org.id),
                    subtitle: consentOrgSubtitle(l10n, org.id),
                    trailing: _ReviewButton(
                      label: l10n.consentReview,
                      onPressed: () => _review(context, org.id),
                    ),
                    onTap: () => _review(context, org.id),
                  ),
                  const SizedBox(height: 10),
                ],
                NoticeBanner(
                  data: NoticeBannerData(
                    icon: Icons.info_outline,
                    label: l10n.consentSafe,
                    background: AppColors.serviceOption,
                    foreground: AppColors.greenText,
                  ),
                ),
                const SizedBox(height: 20),
                SectionHeader(title: l10n.consentYours),
                const SizedBox(height: 8),
                for (final ConsentOrg org in consentOrgs) ...<Widget>[
                  _GrantedCard(
                    icon: org.icon,
                    image: _orgImage(org.id),
                    title: consentOrgName(l10n, org.id),
                    subtitle: consentOrgSubtitle(l10n, org.id),
                    active: grants.isActive(org.id),
                    activeLabel: l10n.consentActive,
                    revokedLabel: l10n.consentRevoked,
                    withdrawLabel: l10n.consentWithdraw,
                    onWithdraw: () => _withdraw(context, org.id),
                  ),
                  const SizedBox(height: 10),
                ],
                for (final ListedConsent consent in remote)
                  if (shown.add(
                    consent.title.trim().toLowerCase(),
                  )) ...<Widget>[
                    _GrantedCard(
                      icon: Icons.verified_user_outlined,
                      image: null,
                      title: consent.title,
                      subtitle: consent.subtitle,
                      active: consent.active,
                      activeLabel: l10n.consentActive,
                      revokedLabel: l10n.consentRevoked,
                    ),
                    const SizedBox(height: 10),
                  ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _review(BuildContext context, String orgId) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => ConsentManagerPage(orgId: orgId)),
    );
  }

  void _withdraw(BuildContext context, String orgId) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => RevokeAccessPage(orgId: orgId)),
    );
  }
}

String? _orgImage(String id) {
  return switch (id) {
    'cbo' || 'awash' => AppImages.moneyBag,
    'ata' => AppImages.sheafOfRice,
    'ethio' => AppImages.speechBalloon,
    'nmis' => AppImages.memo,
    _ => null,
  };
}

class _OrgCard extends StatelessWidget {
  const _OrgCard({
    required this.icon,
    required this.image,
    required this.title,
    required this.subtitle,
    required this.trailing,
    required this.onTap,
  });

  final IconData icon;
  final String? image;
  final String title;
  final String subtitle;
  final Widget trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: DecoratedBox(
        decoration: _cardDecoration(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: <Widget>[
              _OrgIcon(icon: icon, image: image),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(title, style: AppText.listTitle),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: AppText.listSubtitle.copyWith(fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              trailing,
            ],
          ),
        ),
      ),
    );
  }
}

class _OrgIcon extends StatelessWidget {
  const _OrgIcon({required this.icon, this.image});

  final IconData icon;
  final String? image;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.serviceOption,
        shape: BoxShape.circle,
      ),
      child: SizedBox.square(
        dimension: 40,
        child: image == null
            ? Icon(icon, color: AppColors.greenText, size: 22)
            : Padding(
                padding: const EdgeInsets.all(8),
                child: Image.asset(image!, fit: BoxFit.contain),
              ),
      ),
    );
  }
}

class _GrantedCard extends StatelessWidget {
  const _GrantedCard({
    required this.icon,
    required this.image,
    required this.title,
    required this.subtitle,
    required this.active,
    required this.activeLabel,
    required this.revokedLabel,
    this.withdrawLabel,
    this.onWithdraw,
  });

  final IconData icon;
  final String? image;
  final String title;
  final String subtitle;
  final bool active;
  final String activeLabel;
  final String revokedLabel;
  final String? withdrawLabel;
  final VoidCallback? onWithdraw;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: _cardDecoration(),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
        child: Column(
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                _OrgIcon(icon: icon, image: image),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(title, style: AppText.listTitle),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: AppText.listSubtitle.copyWith(fontSize: 13),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                StatusPill(
                  label: active ? activeLabel : revokedLabel,
                  background: active
                      ? AppColors.greenBackground
                      : AppColors.warningFill,
                  foreground: active
                      ? AppColors.toggleOnEnd
                      : AppColors.warningAction,
                ),
              ],
            ),
            if (active &&
                onWithdraw != null &&
                withdrawLabel != null) ...<Widget>[
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: _WithdrawButton(
                  label: withdrawLabel!,
                  onPressed: onWithdraw!,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

BoxDecoration _cardDecoration() {
  return BoxDecoration(
    boxShadow: AppColors.cardShadows,
    color: AppTone.card,
    borderRadius: const BorderRadius.all(Radius.circular(12)),
  );
}

class _ReviewButton extends StatelessWidget {
  const _ReviewButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.buttonFill,
        foregroundColor: AppColors.onFilled,
        elevation: 0,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _WithdrawButton extends StatelessWidget {
  const _WithdrawButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.warningAction,
        backgroundColor: AppColors.surface,
        side: const BorderSide(color: AppColors.warningAction, width: 1.5),
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: const StadiumBorder(),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    );
  }
}
