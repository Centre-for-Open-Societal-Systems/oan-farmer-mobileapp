import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/screen_app_bar.dart';
import '../data/market_board.dart';
import 'harvest_lot_page.dart';

class HarvestPage extends StatelessWidget {
  const HarvestPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool amharic = boardAmharic(l10n);
    final List<HarvestLot> season = <HarvestLot>[
      for (final HarvestLot lot in harvestLots)
        if (!lot.earlier) lot,
    ];
    final List<HarvestLot> earlier = <HarvestLot>[
      for (final HarvestLot lot in harvestLots)
        if (lot.earlier) lot,
    ];
    return Scaffold(
      backgroundColor: pageBackground(context),
      body: Column(
        children: <Widget>[
          ScreenAppBar(title: l10n.myHarvest),
          Expanded(
            child: ListView(
              clipBehavior: Clip.none,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: <Widget>[
                _ClusterCard(l10n: l10n),
                const SizedBox(height: 18),
                Text(l10n.thisSeasonMeher, style: AppText.section),
                const SizedBox(height: 8),
                for (final HarvestLot lot in season) ...<Widget>[
                  _LotCard(lot: lot, amharic: amharic, l10n: l10n),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: 8),
                Text(l10n.earlierSeason, style: AppText.section),
                const SizedBox(height: 8),
                for (final HarvestLot lot in earlier) ...<Widget>[
                  _LotCard(lot: lot, amharic: amharic, l10n: l10n),
                  const SizedBox(height: 10),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ClusterCard extends StatelessWidget {
  const _ClusterCard({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final bool amharic = boardAmharic(l10n);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppTone.card,
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        boxShadow: AppColors.cardShadows,
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(l10n.yourCluster, style: AppText.meta),
            const SizedBox(height: 4),
            Text(
              amharic ? 'የሉሜ ጤፍ ክላስተር' : 'Lume Teff Cluster',
              style: AppText.welcome,
            ),
            const SizedBox(height: 2),
            Text(
              amharic
                  ? 'እጄሬ FCU · ሉሜ ወረዳ፣ ምሥራቅ ሸዋ'
                  : 'Ejere FCU · Lume woreda, East Shewa',
              style: AppText.listSubtitle,
            ),
          ],
        ),
      ),
    );
  }
}

class _LotCard extends StatelessWidget {
  const _LotCard({
    required this.lot,
    required this.amharic,
    required this.l10n,
  });

  final HarvestLot lot;
  final bool amharic;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: lot.lotCode != null,
      label: lot.cropOf(amharic),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: lot.lotCode == null
            ? null
            : () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => HarvestLotPage(lotId: lot.id),
                  ),
                );
              },
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppTone.card,
            borderRadius: const BorderRadius.all(Radius.circular(12)),
            boxShadow: AppColors.cardShadows,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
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
                      Icons.eco_outlined,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(lot.cropOf(amharic), style: AppText.listTitle),
                      Text(lot.detailOf(amharic), style: AppText.listSubtitle),
                    ],
                  ),
                ),
                _StatusPill(state: lot.state, l10n: l10n),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.state, required this.l10n});

  final HarvestState state;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final (String label, Color fill, Color ink) = switch (state) {
      HarvestState.listed => (
        l10n.listedByFcu,
        AppColors.serviceOption,
        AppColors.greenText,
      ),
      HarvestState.unshared => (
        l10n.notSharedYet,
        AppColors.statusFill,
        AppTone.muted,
      ),
      HarvestState.upcoming => (
        l10n.upcomingStatus,
        AppColors.warningFill,
        AppColors.warningText,
      ),
      HarvestState.sold => (
        l10n.soldStatus,
        AppColors.statusFill,
        AppTone.muted,
      ),
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: const BorderRadius.all(Radius.circular(100)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Text(
          label,
          style: AppText.meta.copyWith(color: ink, letterSpacing: 0),
        ),
      ),
    );
  }
}
