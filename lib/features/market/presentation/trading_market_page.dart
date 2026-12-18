import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/screen_app_bar.dart';
import '../application/market_directory.dart';
import '../data/market_board.dart';
import 'market_board_view.dart';

/// One market's prices. The bar matches every other screen.
class TradingMarketPage extends ConsumerWidget {
  const TradingMarketPage({super.key, required this.marketId});

  final String marketId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    ref.watch(marketDirectoryProvider);
    final BoardMarket? market = ref
        .read(marketDirectoryProvider.notifier)
        .marketById(marketId);
    final bool amharic = boardAmharic(l10n);
    final String title = market == null
        ? l10n.marketsTitle
        : l10n.localeName.startsWith('am')
        ? '${market.nameAm} ገበያ'
        : '${market.name} market';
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
                if (market != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      amharic
                          ? '${market.lineAm} · ከቀበሌዎ'
                          : '${market.line} from your kebele',
                      style: AppText.listSubtitle,
                    ),
                  ),
                const MarketBoardView(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
