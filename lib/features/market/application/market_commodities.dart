import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/network/api_result.dart';
import '../../auth/application/auth_providers.dart';
import '../data/market_board.dart';
import '../data/market_prices_api.dart';

/// Price-board quotes. Starts as the cards already on screen, then adds
/// commodities from the market-prices service when that call succeeds.
class MarketCommodities extends Notifier<List<BoardQuote>> {
  final Map<String, BoardQuote> _known = <String, BoardQuote>{
    for (final BoardQuote quote in boardQuotes) quote.id: quote,
  };
  final Set<String> _loadedTypes = <String>{};

  @override
  List<BoardQuote> build() {
    ref.keepAlive();
    Future<void>(() => reload());
    return boardQuotes;
  }

  BoardQuote? quoteById(String id) => _known[id];

  /// Reloads crops. A miss leaves the board already on screen.
  Future<void> reload() async {
    if (!await ref.read(connectivityPortProvider).isOnline) {
      return;
    }
    _loadedTypes.clear();
    state = boardQuotes;
    await loadType('crop');
  }

  /// Crops use `type=crop`. Livestock uses `type=livestock`.
  Future<void> loadType(String type) async {
    final String kind = type.trim().toLowerCase();
    if (kind.isEmpty || _loadedTypes.contains(kind)) {
      return;
    }
    if (!await ref.read(connectivityPortProvider).isOnline) {
      return;
    }
    try {
      final ApiResult result = await MarketPricesApi(
        ref.read(apiClientProvider),
      ).listCommodities(type: kind, limit: 100);
      if (!result.ok) {
        return;
      }
      final List<MarketCommodity> commodities = commoditiesFromResponse(
        result.json,
      );
      if (commodities.isEmpty) {
        return;
      }
      final List<BoardQuote> quotes = appendCommodities(state, commodities);
      _remember(quotes);
      _loadedTypes.add(kind);
      state = quotes;
    } on Object {
      // Keep the cards already on screen.
    }
  }

  /// Name search. Null means the call did not succeed, so the board stays.
  Future<List<BoardQuote>?> search(String name) async {
    final String query = name.trim();
    if (query.isEmpty || !await ref.read(connectivityPortProvider).isOnline) {
      return null;
    }
    try {
      final ApiResult result = await MarketPricesApi(
        ref.read(apiClientProvider),
      ).searchCommodities(query);
      if (!result.ok) {
        return null;
      }
      final List<BoardQuote> quotes = quotesForCommodities(
        commoditiesFromResponse(result.json),
      );
      _remember(quotes);
      return quotes;
    } on Object {
      return null;
    }
  }

  void _remember(Iterable<BoardQuote> quotes) {
    for (final BoardQuote quote in quotes) {
      _known[quote.id] = quote;
    }
  }
}

final marketCommoditiesProvider =
    NotifierProvider<MarketCommodities, List<BoardQuote>>(
      MarketCommodities.new,
    );
