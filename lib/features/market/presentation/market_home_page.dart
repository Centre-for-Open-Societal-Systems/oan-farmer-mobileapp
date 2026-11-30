import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/screen_app_bar.dart';
import 'harvest_page.dart';
import 'market_board_view.dart';
import 'marketplaces_page.dart';

/// Market home. The title bar matches the rest of the app.
class MarketHomePage extends StatelessWidget {
  const MarketHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: pageBackground(context),
      body: Column(
        children: <Widget>[
          ScreenAppBar(
            title: l10n.marketPlace,
            spoken: <String>[
              l10n.marketPlace,
              l10n.marketPlaceTitle,
              l10n.marketPlaceSubtitle,
              l10n.browseMarketsAction,
              l10n.marketPrices,
              l10n.myHarvest,
            ].join('. '),
          ),
          Expanded(
            child: ListView(
              clipBehavior: Clip.none,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: <Widget>[
                const Center(
                  child: Icon(
                    Icons.shopping_cart_outlined,
                    size: 62,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  l10n.marketPlaceTitle,
                  textAlign: TextAlign.center,
                  style: AppText.pageTitle.copyWith(fontSize: 26, height: 1.2),
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.marketPlaceSubtitle,
                  textAlign: TextAlign.center,
                  style: AppText.listSubtitle.copyWith(fontSize: 15),
                ),
                const SizedBox(height: 20),
                _BrowseCard(
                  label: l10n.browseMarketsAction,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const MarketplacesPage(),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 20),
                const MarketBoardView(),
                const SizedBox(height: 8),
                AppButton.secondary(
                  label: l10n.myHarvest,
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const HarvestPage(),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BrowseCard extends StatelessWidget {
  const _BrowseCard({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppTone.card,
            borderRadius: const BorderRadius.all(Radius.circular(12)),
            boxShadow: AppColors.cardShadows,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: <Widget>[
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.serviceOption,
                      borderRadius: const BorderRadius.all(Radius.circular(12)),
                    ),
                    child: const SizedBox.square(
                      dimension: 40,
                      child: Icon(
                        Icons.shopping_cart_outlined,
                        color: AppColors.primary,
                        size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Text(label, style: AppText.listTitle)),
                  Icon(Icons.chevron_right, color: AppTone.muted),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
