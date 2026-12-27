import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/network/api_result.dart';
import '../../auth/application/auth_providers.dart';
import '../../profile/application/remote_profile.dart';
import '../../profile/data/profile_api.dart';
import '../../weather/application/weather_providers.dart';
import '../data/market_board.dart';
import '../data/market_prices_api.dart';

/// Markets for one chip or search. Null means the screen keeps its saved list.
class MarketListing {
  const MarketListing({required this.key, required this.markets});

  final String key;
  final List<BoardMarket> markets;
}

/// Loads marketplaces for the markets screen. A failed call leaves the list up.
class MarketDirectory extends Notifier<MarketListing?> {
  final Map<String, BoardMarket> _known = <String, BoardMarket>{
    for (final BoardMarket market in boardMarkets) market.id: market,
  };
  final Map<String, List<BoardMarket>> _cache = <String, List<BoardMarket>>{};
  int _ticket = 0;

  @override
  MarketListing? build() {
    ref.keepAlive();
    return null;
  }

  BoardMarket? marketById(String id) => _known[id] ?? boardMarketById(id);

  Future<void> show({required String selection, String search = ''}) async {
    final int ticket = ++_ticket;
    final String query = search.trim();
    final String key = query.isEmpty ? selection : 'search:$query';
    final List<BoardMarket>? cached = _cache[key];
    if (cached != null) {
      state = MarketListing(key: key, markets: cached);
      return;
    }
    if (!await ref.read(connectivityPortProvider).isOnline) {
      return;
    }
    try {
      final List<PriceMarket>? markets = query.isNotEmpty
          ? await _search(query)
          : await _selection(selection);
      if (ticket != _ticket || markets == null || markets.isEmpty) {
        return;
      }
      final bool nearby = query.isEmpty && selection == 'nearest';
      final List<BoardMarket> board = boardMarketsFromPrices(
        markets,
        nearby: nearby,
      );
      for (final BoardMarket market in board) {
        _known[market.id] = market;
      }
      _cache[key] = board;
      if (ticket != _ticket) {
        return;
      }
      state = MarketListing(key: key, markets: board);
    } on Object {
      // Keep the markets already on screen.
    }
  }

  Future<List<PriceMarket>?> _selection(String selection) async {
    final MarketPricesApi api = MarketPricesApi(ref.read(apiClientProvider));
    if (selection == 'all') {
      final List<PriceMarket>? listed = await _pages(
        (int page) => api.listMarkets(page: page, limit: 100),
      );
      final List<PriceMarket>? alias = await _pages(
        (int page) => api.listMarketplaces(page: page, limit: 20),
      );
      if (listed == null && alias == null) {
        return null;
      }
      return mergeMarkets(
        listed ?? const <PriceMarket>[],
        alias ?? const <PriceMarket>[],
      );
    }
    if (selection == 'nearest') {
      return _nearby(api);
    }
    return _pages(
      (int page) => api.marketsByRegion(selection, limit: 20, page: page),
    );
  }

  Future<List<PriceMarket>?> _nearby(MarketPricesApi api) async {
    final FarmerDashboard? dashboard = ref
        .read(remoteProfileProvider)
        .asData
        ?.value
        .dashboard;
    final String region = dashboard?.region.trim() ?? '';
    final String zone = dashboard?.zone.trim() ?? '';
    final String woreda = dashboard?.woreda.trim() ?? '';
    if (region.isNotEmpty && zone.isNotEmpty && woreda.isNotEmpty) {
      final ApiResult result = await api.nearbyMarketsByPlace(
        region: region,
        zone: zone,
        woreda: woreda,
      );
      if (!result.ok) {
        return null;
      }
      return marketsFromResponse(result.json);
    }
    double lat = 9.02497;
    double lon = 38.74689;
    try {
      final city = await ref.read(selectedCityProvider.future);
      lat = city.lat;
      lon = city.lon;
    } on Object {
      // Addis Ababa is the home city when no saved city is ready.
    }
    final ApiResult result = await api.nearbyMarketsByCoordinates(
      lat: lat,
      lon: lon,
    );
    if (!result.ok) {
      return null;
    }
    return marketsFromResponse(result.json);
  }

  Future<List<PriceMarket>?> _search(String query) {
    final MarketPricesApi api = MarketPricesApi(ref.read(apiClientProvider));
    return _pages(
      (int page) => api.searchMarkets(query, limit: 20, page: page),
    );
  }

  Future<List<PriceMarket>?> _pages(
    Future<ApiResult> Function(int page) call,
  ) async {
    final List<PriceMarket> markets = <PriceMarket>[];
    for (int page = 1; page <= 20; page++) {
      final ApiResult result = await call(page);
      if (!result.ok) {
        return page == 1 ? null : markets;
      }
      markets.addAll(marketsFromResponse(result.json));
      if (!marketPageHasNext(result.json)) {
        return markets;
      }
    }
    return markets;
  }
}

final marketDirectoryProvider =
    NotifierProvider<MarketDirectory, MarketListing?>(MarketDirectory.new);
