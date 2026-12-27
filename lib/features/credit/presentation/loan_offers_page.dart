import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_images.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/network/api_result.dart';
import '../../../core/widgets/busy_overlay.dart';
import '../../../core/widgets/chip_strip.dart';
import '../../../core/widgets/light_app_bar.dart';
import '../../../core/widgets/loading_skeleton.dart';
import '../../../core/widgets/menu_row.dart';
import '../../../core/widgets/status_pill.dart';
import '../../auth/application/auth_providers.dart';
import '../../auth/data/local_account.dart';
import '../application/credit_consent.dart';
import '../application/loan_offers.dart';
import '../data/catalog_api.dart';
import '../data/consent_api.dart';
import '../data/credit_catalog.dart';
import 'loan_detail_page.dart';

class LoanOffersPage extends ConsumerStatefulWidget {
  const LoanOffersPage({super.key});

  @override
  ConsumerState<LoanOffersPage> createState() => _LoanOffersPageState();
}

class _LoanOffersPageState extends ConsumerState<LoanOffersPage> {
  String? _category;
  bool _opening = false;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool incomeGranted = ref.watch(incomeConsentProvider);
    final List<LoanProduct> products = ref.watch(loanOffersProvider);
    final bool loading = ref.watch(loanOffersProvider.notifier).loading;
    final List<String> labels = <String>[
      l10n.pestFilterAll,
      l10n.loanFilterSeed,
      l10n.loanFilterInput,
      l10n.livestock,
    ];
    final List<String?> ids = <String?>[null, 'seed', 'input', 'livestock'];
    final List<LoanProduct> visible = <LoanProduct>[
      for (final LoanProduct product in products)
        if (_category == null || product.categoryId == _category) product,
    ];

    return BusyOverlay(
      busy: _opening,
      child: Scaffold(
        backgroundColor: pageBackground(context),
        body: Column(
          children: <Widget>[
            LightAppBar(title: l10n.loanOffers),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                children: <Widget>[
                  ChipStrip(
                    labels: labels,
                    selectedIndex: ids.indexOf(_category),
                    padding: EdgeInsets.zero,
                    onSelected: (int index) =>
                        setState(() => _category = ids[index]),
                  ),
                  const SizedBox(height: 16),
                  if (loading && visible.isEmpty)
                    LoadingSkeleton(label: l10n.loadingEllipsis),
                  for (final LoanProduct product in visible) ...<Widget>[
                    MenuRow(
                      icon: Icons.account_balance_outlined,
                      image: AppImages.moneyBag,
                      iconBackground: AppColors.serviceOption,
                      circularIcon: true,
                      radius: 12,
                      label: product.name,
                      subtitle: product.offerLine,
                      showChevron: false,
                      trailing: _OfferBadge(
                        needsConsent:
                            product.needsIncomeConsent && !incomeGranted,
                        eligible: l10n.loanEligible,
                        consent: l10n.consentNeeded,
                      ),
                      onTap: () => _openLoan(product),
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openLoan(LoanProduct product) async {
    if (_opening) {
      return;
    }
    setState(() => _opening = true);
    final ConsentApi consent = ConsentApi(ref.read(apiClientProvider));
    await ref
        .read(accountStoreProvider)
        .keepSession(await consent.refreshSession());
    final ApiResult productResult = await CatalogApi(
      ref.read(apiClientProvider),
    ).product(product.id);
    final ApiResult reasonsResult = await consent.reasons();
    final ApiResult fieldsResult = await consent.allowedFields();
    if (!mounted) {
      return;
    }
    final LoanProduct? remote = productFromDetail(productResult.json);
    if (remote != null) {
      rememberLoanOffers(<LoanProduct>[remote, ...loanProducts]);
    }
    setState(() => _opening = false);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LoanDetailPage(
          productId: product.id,
          product: remote ?? product,
          reasons: reasonsFromConsent(reasonsResult.json),
          fields: fieldsFromConsent(fieldsResult.json),
        ),
      ),
    );
  }
}

class _OfferBadge extends StatelessWidget {
  const _OfferBadge({
    required this.needsConsent,
    required this.eligible,
    required this.consent,
  });

  final bool needsConsent;
  final String eligible;
  final String consent;

  @override
  Widget build(BuildContext context) {
    if (needsConsent) {
      return StatusPill(
        label: consent,
        background: AppColors.warningFill,
        foreground: const Color(0xFF8A6232),
      );
    }
    return StatusPill(
      label: eligible,
      background: AppColors.serviceOption,
      foreground: AppColors.greenText,
    );
  }
}
