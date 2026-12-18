import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/screen_app_bar.dart';
import '../application/market_commodities.dart';
import '../data/market_board.dart';

class CommodityPage extends ConsumerWidget {
  const CommodityPage({super.key, required this.quoteId});

  final String quoteId;

  BoardQuote? _quote(WidgetRef ref) {
    for (final BoardQuote quote in ref.watch(marketCommoditiesProvider)) {
      if (quote.id == quoteId) {
        return quote;
      }
    }
    return ref.read(marketCommoditiesProvider.notifier).quoteById(quoteId) ??
        boardQuoteById(quoteId);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final BoardQuote? quote = _quote(ref);
    final bool amharic = boardAmharic(l10n);
    final String title = quote?.nameOf(amharic) ?? l10n.marketPrices;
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
                if (quote == null)
                  Text(l10n.noValidatedPrice, style: AppText.listSubtitle)
                else ...<Widget>[
                  _PriceCard(quote: quote, l10n: l10n),
                  if (quote.detail != null) ...<Widget>[
                    const SizedBox(height: 12),
                    _BandCard(detail: quote.detail!, l10n: l10n),
                    const SizedBox(height: 18),
                    Text(l10n.priceHistoryAdama, style: AppText.section),
                    const SizedBox(height: 12),
                    _History(detail: quote.detail!),
                    const SizedBox(height: 18),
                    Text(l10n.otherMarkets, style: AppText.section),
                    const SizedBox(height: 8),
                    for (final OtherMarketPrice stop
                        in quote.detail!.others) ...<Widget>[
                      _OtherCard(stop: stop, amharic: amharic),
                      const SizedBox(height: 10),
                    ],
                  ],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PriceCard extends StatelessWidget {
  const _PriceCard({required this.quote, required this.l10n});

  final BoardQuote quote;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final QuoteDetail? detail = quote.detail;
    final bool up = (quote.change ?? 0) >= 0;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppTone.card,
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        boxShadow: AppColors.cardShadows,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(l10n.producerPriceAdama, style: AppText.meta),
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: <Widget>[
                Text(
                  quote.amount ?? '—',
                  style: AppText.pageTitle.copyWith(fontSize: 32),
                ),
                if (quote.amount != null) ...<Widget>[
                  const SizedBox(width: 6),
                  Text(quote.unit, style: AppText.listSubtitle),
                ],
              ],
            ),
            if (detail != null) ...<Widget>[
              const SizedBox(height: 4),
              Text(
                l10n.priceFromLine(detail.range, detail.pricedOn),
                style: AppText.listSubtitle,
              ),
              const SizedBox(height: 4),
              Text(
                l10n.sinceChange(
                  formatBoardChange(quote.change ?? 0),
                  detail.sinceDate,
                ),
                style: AppText.priceChange.copyWith(
                  color: up ? AppTone.positive : AppTone.negative,
                ),
              ),
            ] else
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  quote.amount == null
                      ? l10n.noValidatedPrice
                      : '${formatBoardChange(quote.change ?? 0)} · ${quote.asOf ?? ''}',
                  style: AppText.listSubtitle.copyWith(
                    color: quote.amount == null
                        ? AppTone.positive
                        : AppTone.muted,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _BandCard extends StatelessWidget {
  const _BandCard({required this.detail, required this.l10n});

  final QuoteDetail detail;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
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
            for (final PriceBand band in detail.bands)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        _label(l10n, band.labelKey),
                        style: AppText.listTitle,
                      ),
                    ),
                    Text(band.range, style: AppText.listTitle),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _label(AppLocalizations l10n, String key) {
    return switch (key) {
      'wholesale' => l10n.wholesaleBand,
      'retail' => l10n.retailBand,
      _ => l10n.producerBand,
    };
  }
}

class _History extends StatelessWidget {
  const _History({required this.detail});

  final QuoteDetail detail;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 140,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          for (int index = 0; index < detail.history.length; index++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: <Widget>[
                    Expanded(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: FractionallySizedBox(
                          heightFactor: detail.history[index],
                          widthFactor: 0.7,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: index == detail.history.length - 1
                                  ? AppColors.buttonFill
                                  : AppColors.serviceOption,
                              borderRadius: const BorderRadius.all(
                                Radius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      detail.historyLabels[index],
                      textAlign: TextAlign.center,
                      style: AppText.meta.copyWith(fontSize: 9),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _OtherCard extends StatelessWidget {
  const _OtherCard({required this.stop, required this.amharic});

  final OtherMarketPrice stop;
  final bool amharic;

  @override
  Widget build(BuildContext context) {
    final bool up = stop.change >= 0;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppTone.card,
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        boxShadow: AppColors.cardShadows,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 16, 12),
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
                  Icons.shopping_bag_outlined,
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
                  Text(stop.nameOf(amharic), style: AppText.listTitle),
                  Text(stop.lineOf(amharic), style: AppText.listSubtitle),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                Text(stop.amount, style: AppText.price),
                Text(stop.unit, style: AppText.priceUnit),
                Text(
                  '${formatBoardChange(stop.change)} · ${stop.asOf}',
                  style: AppText.priceChange.copyWith(
                    color: up ? AppTone.positive : AppTone.negative,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
