import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/screen_app_bar.dart';
import '../data/market_board.dart';

class HarvestLotPage extends StatelessWidget {
  const HarvestLotPage({super.key, required this.lotId});

  final String lotId;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final HarvestLot? lot = harvestLotById(lotId);
    final bool amharic = boardAmharic(l10n);
    final String title = lot == null
        ? l10n.myHarvest
        : '${lot.cropOf(amharic)} · ${amharic ? 'እርሻ 1' : 'Parcel 1'}';
    return Scaffold(
      backgroundColor: pageBackground(context),
      body: Column(
        children: <Widget>[
          ScreenAppBar(title: title),
          Expanded(
            child: ListView(
              clipBehavior: Clip.none,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: <Widget>[
                if (lot == null)
                  Text(l10n.noValidatedPrice, style: AppText.listSubtitle)
                else ...<Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(lot.lotCode ?? '', style: AppText.welcome),
                      ),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.serviceOption,
                          borderRadius: const BorderRadius.all(
                            Radius.circular(100),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          child: Text(
                            l10n.listedByFcu,
                            style: AppText.meta.copyWith(
                              color: AppColors.greenText,
                              letterSpacing: 0,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _Facts(lot: lot),
                  const SizedBox(height: 16),
                  Text(l10n.lotStatus, style: AppText.section),
                  const SizedBox(height: 8),
                  _StatusCard(l10n: l10n),
                  const SizedBox(height: 16),
                  _PriceCard(l10n: l10n, offer: lot.offer ?? '—'),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Facts extends StatelessWidget {
  const _Facts({required this.lot});

  final HarvestLot lot;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final List<(String, String)> rows = <(String, String)>[
      (l10n.cropField, lot.variety ?? lot.crop),
      (
        l10n.localeName.startsWith('am') ? 'የተዘራበት' : 'Sowing date',
        lot.sown ?? '—',
      ),
      (
        l10n.localeName.startsWith('am') ? 'የተሰበሰበበት' : 'Harvested',
        lot.harvested ?? '—',
      ),
      (
        l10n.localeName.startsWith('am') ? 'የእርስዎ ድርሻ' : 'Your share in lot',
        lot.share ?? '—',
      ),
      (l10n.localeName.startsWith('am') ? 'ቀበሌ' : 'Kebele', lot.kebele ?? '—'),
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppTone.card,
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        boxShadow: AppColors.cardShadows,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Column(
          children: <Widget>[
            for (final (String label, String value) in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  children: <Widget>[
                    Expanded(child: Text(label, style: AppText.listSubtitle)),
                    Text(value, style: AppText.listTitle),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final List<(String, String, bool)> steps = <(String, String, bool)>[
      (l10n.sharedWithAgriGebeya, '10 Nov', true),
      (l10n.listedByFcu, '11 Nov', true),
      (l10n.buyerAgreed, '—', false),
      (l10n.deliveredStatus, '—', false),
      (l10n.paidStatus, '—', false),
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppTone.card,
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        boxShadow: AppColors.cardShadows,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          children: <Widget>[
            for (final (String label, String date, bool done) in steps)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: <Widget>[
                    Icon(
                      Icons.circle,
                      size: 10,
                      color: done ? AppColors.primary : AppColors.toggleOff,
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(label, style: AppText.listTitle)),
                    Text(date, style: AppText.listSubtitle),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PriceCard extends StatelessWidget {
  const _PriceCard({required this.l10n, required this.offer});

  final AppLocalizations l10n;
  final String offer;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppTone.card,
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        boxShadow: AppColors.cardShadows,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          children: <Widget>[
            _line(l10n.offerPriceLabel, offer),
            _line(l10n.salePriceLabel, l10n.shownAfterSale),
          ],
        ),
      ),
    );
  }

  Widget _line(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: <Widget>[
          Expanded(child: Text(label, style: AppText.listSubtitle)),
          Text(value, style: AppText.listTitle),
        ],
      ),
    );
  }
}
