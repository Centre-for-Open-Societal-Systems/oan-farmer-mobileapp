import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/chip_strip.dart';
import '../../../core/widgets/section_header.dart';
import '../data/market_board.dart';
import 'commodity_page.dart';

/// Prices block shared by the market home and the prices screen.
class MarketBoardView extends StatefulWidget {
  const MarketBoardView({super.key, this.crops = true});

  final bool crops;

  @override
  State<MarketBoardView> createState() => _MarketBoardViewState();
}

class _MarketBoardViewState extends State<MarketBoardView> {
  int _region = 0;
  late bool _crops;
  int _group = 0;

  @override
  void initState() {
    super.initState();
    _crops = widget.crops;
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool amharic = boardAmharic(l10n);
    final List<String> regions = <String>[
      l10n.regionNearest,
      l10n.regionAll,
      l10n.regionOromia,
      l10n.regionAmhara,
      l10n.regionSidama,
    ];
    final List<String> groups = <String>[
      l10n.cropAll,
      l10n.cropCereals,
      l10n.cropPulses,
      l10n.cropOilseeds,
      l10n.cropVegetables,
    ];
    final CropGroup? selected = switch (_group) {
      1 => CropGroup.cereal,
      2 => CropGroup.pulse,
      3 => CropGroup.oilseed,
      4 => CropGroup.vegetable,
      _ => null,
    };
    final bool pricedHere = _region == 0 || _region == 1 || _region == 2;
    final List<BoardQuote> visible = pricedHere
        ? <BoardQuote>[
            for (final BoardQuote quote in boardQuotes)
              if (quote.kind == (_crops ? BoardKind.crop : BoardKind.livestock))
                if (!_crops || selected == null || quote.group == selected)
                  quote,
          ]
        : const <BoardQuote>[];
    final List<BoardQuote> yours = <BoardQuote>[
      for (final BoardQuote quote in visible)
        if (quote.yours) quote,
    ];
    final List<BoardQuote> others = <BoardQuote>[
      for (final BoardQuote quote in visible)
        if (!quote.yours) quote,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SectionHeader(
          title: l10n.marketPrices.toUpperCase(),
          titleStyle: AppText.section,
          actionLabel: l10n.refresh,
          onAction: () => setState(() {
            _region = 0;
            _crops = true;
            _group = 0;
          }),
        ),
        Text(l10n.nearestMarketLine, style: AppText.listSubtitle),
        const SizedBox(height: 12),
        ChipStrip(
          labels: regions,
          selectedIndex: _region,
          padding: EdgeInsets.zero,
          onSelected: (int index) => setState(() => _region = index),
        ),
        const SizedBox(height: 12),
        DecoratedBox(
          decoration: BoxDecoration(
            color: AppTone.card,
            borderRadius: const BorderRadius.all(Radius.circular(12)),
            boxShadow: AppColors.cardShadows,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _KindToggle(
                  crops: _crops,
                  cropsLabel: l10n.crops,
                  livestockLabel: l10n.livestock,
                  onChanged: (bool crops) => setState(() => _crops = crops),
                ),
                const SizedBox(height: 12),
                ChipStrip(
                  labels: groups,
                  selectedIndex: _group,
                  padding: EdgeInsets.zero,
                  onSelected: (int index) => setState(() => _group = index),
                ),
                if (visible.isEmpty) ...<Widget>[
                  const SizedBox(height: 16),
                  Text(l10n.noValidatedPrice, style: AppText.listSubtitle),
                ],
              ],
            ),
          ),
        ),
        if (yours.isNotEmpty) ...<Widget>[
          const SizedBox(height: 16),
          Text(l10n.yourCrops, style: AppText.meta),
          const SizedBox(height: 8),
          for (final BoardQuote quote in yours) ...<Widget>[
            _QuoteCard(
              quote: quote,
              amharic: amharic,
              empty: l10n.noValidatedPrice,
            ),
            const SizedBox(height: 10),
          ],
        ],
        if (others.isNotEmpty) ...<Widget>[
          const SizedBox(height: 6),
          Text(
            _crops ? l10n.allCommoditiesAdama : l10n.livestockSection,
            style: AppText.meta,
          ),
          const SizedBox(height: 8),
          for (final BoardQuote quote in others) ...<Widget>[
            _QuoteCard(
              quote: quote,
              amharic: amharic,
              empty: l10n.noValidatedPrice,
            ),
            const SizedBox(height: 10),
          ],
        ],
      ],
    );
  }
}

class _KindToggle extends StatelessWidget {
  const _KindToggle({
    required this.crops,
    required this.cropsLabel,
    required this.livestockLabel,
    required this.onChanged,
  });

  final bool crops;
  final String cropsLabel;
  final String livestockLabel;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.greenBackground,
        borderRadius: const BorderRadius.all(Radius.circular(12)),
      ),
      child: Row(
        children: <Widget>[
          _KindSide(
            label: cropsLabel,
            selected: crops,
            onTap: () => onChanged(true),
          ),
          _KindSide(
            label: livestockLabel,
            selected: !crops,
            onTap: () => onChanged(false),
          ),
        ],
      ),
    );
  }
}

class _KindSide extends StatelessWidget {
  const _KindSide({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: selected ? AppColors.buttonFill : const Color(0x00000000),
              borderRadius: const BorderRadius.all(Radius.circular(12)),
            ),
            child: SizedBox(
              height: 40,
              child: Center(
                child: Text(
                  label,
                  style: AppText.listTitle.copyWith(
                    color: selected ? AppColors.onFilled : AppTone.ink,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _QuoteCard extends StatelessWidget {
  const _QuoteCard({
    required this.quote,
    required this.amharic,
    required this.empty,
  });

  final BoardQuote quote;
  final bool amharic;
  final String empty;

  @override
  Widget build(BuildContext context) {
    final bool priced = quote.amount != null && quote.change != null;
    final Color changeColor = (quote.change ?? 0) >= 0
        ? AppTone.positive
        : AppTone.negative;
    return Semantics(
      button: true,
      label: quote.nameOf(amharic),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => CommodityPage(quoteId: quote.id),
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
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(quote.nameOf(amharic), style: AppText.listTitle),
                      const SizedBox(height: 2),
                      Text(
                        quote.subtitleOf(amharic),
                        style: AppText.listSubtitle,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: <Widget>[
                        Text(quote.amount ?? '—', style: AppText.price),
                        if (quote.amount != null) ...<Widget>[
                          const SizedBox(width: 4),
                          Text(quote.unit, style: AppText.priceUnit),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    if (priced)
                      Text(
                        '${formatBoardChange(quote.change!)} · ${quote.asOf}',
                        style: AppText.priceChange.copyWith(color: changeColor),
                      )
                    else
                      Text(
                        empty,
                        style: AppText.priceChange.copyWith(
                          color: AppTone.positive,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
