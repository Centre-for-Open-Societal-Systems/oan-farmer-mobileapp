import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/chip_strip.dart';
import '../../../core/widgets/screen_app_bar.dart';
import '../application/market_directory.dart';
import '../data/market_board.dart';
import 'trading_market_page.dart';

class MarketplacesPage extends ConsumerStatefulWidget {
  const MarketplacesPage({super.key});

  @override
  ConsumerState<MarketplacesPage> createState() => _MarketplacesPageState();
}

class _MarketplacesPageState extends ConsumerState<MarketplacesPage> {
  final TextEditingController _query = TextEditingController();
  Timer? _searchTimer;
  int _region = 0;

  @override
  void initState() {
    super.initState();
    Future<void>(() => _load());
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    _query.dispose();
    super.dispose();
  }

  String get _selection {
    return switch (_region) {
      1 => 'all',
      2 => 'Oromia',
      3 => 'Amhara',
      4 => 'Sidama',
      _ => 'nearest',
    };
  }

  String get _requestKey {
    final String query = _query.text.trim();
    if (query.isNotEmpty) {
      return 'search:$query';
    }
    return _selection;
  }

  Future<void> _load() {
    return ref
        .read(marketDirectoryProvider.notifier)
        .show(selection: _selection, search: _query.text);
  }

  void _onSearchChanged(String _) {
    _searchTimer?.cancel();
    setState(() {});
    _searchTimer = Timer(const Duration(milliseconds: 350), () {
      unawaited(_load());
    });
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
    final String regionId = switch (_region) {
      1 => 'all',
      2 => 'oromia',
      3 => 'amhara',
      4 => 'sidama',
      _ => 'nearest',
    };
    final MarketListing? listing = ref.watch(marketDirectoryProvider);
    final List<BoardMarket> markets =
        listing != null && listing.key == _requestKey
        ? listing.markets
        : marketsFor(regionId: regionId, query: _query.text);
    return Scaffold(
      backgroundColor: pageBackground(context),
      body: Column(
        children: <Widget>[
          ScreenAppBar(title: l10n.marketsTitle),
          Expanded(
            child: ListView(
              clipBehavior: Clip.none,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppTone.card,
                          borderRadius: const BorderRadius.all(
                            Radius.circular(12),
                          ),
                          border: Border.all(color: AppColors.buttonBorder),
                        ),
                        child: TextField(
                          controller: _query,
                          onChanged: _onSearchChanged,
                          style: AppText.listTitle.copyWith(
                            fontWeight: AppTheme.regular,
                          ),
                          decoration: InputDecoration(
                            isDense: true,
                            border: InputBorder.none,
                            hintText: l10n.searchMarketsHint,
                            hintStyle: AppText.listSubtitle,
                            prefixIcon: Icon(
                              Icons.search,
                              color: AppTone.muted,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 12,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      height: 48,
                      child: FilledButton(
                        onPressed: () {
                          _searchTimer?.cancel();
                          setState(() {});
                          unawaited(_load());
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.buttonFill,
                          foregroundColor: AppColors.onFilled,
                          elevation: 0,
                          minimumSize: const Size(88, 48),
                          maximumSize: const Size(120, 48),
                          shape: const RoundedRectangleBorder(
                            borderRadius: BorderRadius.all(Radius.circular(12)),
                          ),
                          textStyle: const TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontFamilyFallback: AppTheme.fontFamilyFallback,
                            fontSize: 15,
                            fontWeight: AppTheme.semiBold,
                          ),
                        ),
                        child: Text(l10n.searchAction),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ChipStrip(
                  labels: regions,
                  selectedIndex: _region,
                  padding: EdgeInsets.zero,
                  onSelected: (int index) {
                    setState(() => _region = index);
                    unawaited(_load());
                  },
                ),
                const SizedBox(height: 16),
                Text(l10n.nearestToKebele, style: AppText.meta),
                const SizedBox(height: 8),
                for (final BoardMarket market in markets) ...<Widget>[
                  _MarketCard(market: market, amharic: amharic, l10n: l10n),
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

class _MarketCard extends StatelessWidget {
  const _MarketCard({
    required this.market,
    required this.amharic,
    required this.l10n,
  });

  final BoardMarket market;
  final bool amharic;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: market.nameOf(amharic),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => TradingMarketPage(marketId: market.id),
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
                      Text(market.nameOf(amharic), style: AppText.listTitle),
                      Text(market.lineOf(amharic), style: AppText.listSubtitle),
                    ],
                  ),
                ),
                if (market.nearest)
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
                        l10n.nearestBadge,
                        style: AppText.meta.copyWith(
                          color: AppColors.greenText,
                          letterSpacing: 0,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
