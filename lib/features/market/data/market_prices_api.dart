import 'package:flutter/foundation.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_result.dart';
import 'market_board.dart';

/// One commodity from the market-prices catalog.
class MarketCommodity {
  const MarketCommodity({
    required this.id,
    required this.name,
    required this.commodityType,
    required this.subcategory,
    required this.unit,
  });

  final int id;
  final String name;
  final String commodityType;
  final String subcategory;
  final String unit;
}

/// Farmer-service calls for the market price catalog.
class MarketPricesApi {
  const MarketPricesApi(this.client);

  final ApiClient client;

  Future<ApiResult> listCommodities({
    int page = 1,
    int limit = 100,
    String? type,
  }) {
    final Map<String, String> query = <String, String>{'limit': '$limit'};
    if (type != null && type.trim().isNotEmpty) {
      query['type'] = type.trim();
    } else {
      query['page'] = '$page';
    }
    return _get(ApiEndpoints.marketCommodities, query);
  }

  Future<ApiResult> searchCommodities(String name, {int limit = 20}) {
    return _get(ApiEndpoints.marketCommodities, <String, String>{
      'search': name,
      'limit': '$limit',
    });
  }

  Future<ApiResult> listMarkets({int page = 1, int limit = 100}) {
    return _get(ApiEndpoints.marketMarkets, <String, String>{
      'page': '$page',
      'limit': '$limit',
    });
  }

  Future<ApiResult> marketsByRegion(
    String region, {
    int limit = 20,
    int page = 1,
  }) {
    return _get(ApiEndpoints.marketMarkets, <String, String>{
      'region': region,
      'limit': '$limit',
      if (page > 1) 'page': '$page',
    });
  }

  Future<ApiResult> searchMarkets(
    String search, {
    int limit = 20,
    int page = 1,
  }) {
    return _get(ApiEndpoints.marketMarkets, <String, String>{
      'search': search,
      'limit': '$limit',
      if (page > 1) 'page': '$page',
    });
  }

  Future<ApiResult> nearbyMarketsByCoordinates({
    required double lat,
    required double lon,
    double radiusKm = 150,
    int limit = 5,
  }) {
    return _get(ApiEndpoints.marketMarketsNearby, <String, String>{
      'lat': _coord(lat),
      'lon': _coord(lon),
      'radius_km': _coord(radiusKm),
      'limit': '$limit',
    });
  }

  Future<ApiResult> nearbyMarketsByPlace({
    required String region,
    required String zone,
    required String woreda,
  }) {
    return _get(ApiEndpoints.marketMarketsNearby, <String, String>{
      'region': region,
      'zone': zone,
      'woreda': woreda,
    });
  }

  /// Same rows as [listMarkets]. The first page omits `page`, matching the alias.
  Future<ApiResult> listMarketplaces({int limit = 20, int page = 1}) {
    return _get(ApiEndpoints.marketMarketplaces, <String, String>{
      'limit': '$limit',
      if (page > 1) 'page': '$page',
    });
  }

  /// Prints the call and the response body.
  Future<ApiResult> _get(String path, Map<String, String> query) async {
    final String url = '${ApiEndpoints.marketplaceBaseUrl}$path';
    debugPrint('Market prices API GET $url query=$query');
    final ApiResult result = await client.get(
      path,
      query: query,
      baseUrl: ApiEndpoints.marketplaceBaseUrl,
    );
    final String detail = result.message == null ? '' : ' ${result.message}';
    debugPrint(
      'Market prices API GET $url -> ${result.statusCode} ${result.status.name}$detail\n${result.body}',
    );
    return result;
  }
}

String _coord(double value) {
  if (value == value.roundToDouble()) {
    return value.round().toString();
  }
  return value.toString();
}

/// Reads `data` rows. Rows without an id or name are skipped.
List<MarketCommodity> commoditiesFromResponse(Map<String, Object?>? json) {
  if (json == null) {
    return const <MarketCommodity>[];
  }
  final Object? data = json['data'];
  if (data is! List) {
    return const <MarketCommodity>[];
  }
  final List<MarketCommodity> commodities = <MarketCommodity>[];
  for (final Object? row in data) {
    final MarketCommodity? commodity = _commodity(row);
    if (commodity != null) {
      commodities.add(commodity);
    }
  }
  return commodities;
}

/// Keeps the current board, then appends commodities that are not on it yet.
List<BoardQuote> boardWithCommodities(List<MarketCommodity> commodities) {
  return appendCommodities(boardQuotes, commodities);
}

/// Appends commodities whose names are not already on [current].
List<BoardQuote> appendCommodities(
  List<BoardQuote> current,
  List<MarketCommodity> commodities,
) {
  final Set<String> seen = <String>{
    for (final BoardQuote quote in current) _nameKey(quote.name),
  };
  return <BoardQuote>[
    ...current,
    for (final MarketCommodity commodity in commodities)
      if (seen.add(_nameKey(commodity.name))) quoteForCommodity(commodity),
  ];
}

/// Search hits, using an existing price card when the name already has one.
List<BoardQuote> quotesForCommodities(List<MarketCommodity> commodities) {
  final Set<String> seen = <String>{};
  final List<BoardQuote> quotes = <BoardQuote>[];
  for (final MarketCommodity commodity in commodities) {
    if (!seen.add(_nameKey(commodity.name))) {
      continue;
    }
    quotes.add(quoteForCommodity(commodity));
  }
  return quotes;
}

BoardQuote quoteForCommodity(MarketCommodity commodity) {
  final BoardQuote? known = _knownQuote(commodity.name);
  if (known != null) {
    return known;
  }
  final String unit = commodity.unit.trim();
  final String line = unit.isEmpty ? commodity.subcategory.trim() : unit;
  return BoardQuote(
    id: '${commodity.id}',
    kind: commodity.commodityType.trim().toLowerCase() == 'livestock'
        ? BoardKind.livestock
        : BoardKind.crop,
    group: cropGroupFor(commodity.subcategory),
    name: commodity.name.trim(),
    nameAm: commodity.name.trim(),
    subtitle: line,
    subtitleAm: line,
    unit: unit.isEmpty ? 'ETB/qt' : unit,
  );
}

CropGroup? cropGroupFor(String subcategory) {
  return switch (subcategory.trim().toLowerCase()) {
    'cereals' || 'cereal' => CropGroup.cereal,
    'pulses' || 'pulse' => CropGroup.pulse,
    'oilseeds' || 'oilseed' => CropGroup.oilseed,
    'vegetables' || 'vegetable' => CropGroup.vegetable,
    _ => null,
  };
}

MarketCommodity? _commodity(Object? row) {
  if (row is! Map) {
    return null;
  }
  final int? id = _id(row['id']);
  final String name = _text(row['name']);
  if (id == null || name.isEmpty) {
    return null;
  }
  return MarketCommodity(
    id: id,
    name: name,
    commodityType: _text(row['commodity_type']),
    subcategory: _text(row['subcategory']),
    unit: _text(row['unit']),
  );
}

BoardQuote? _knownQuote(String name) {
  final String key = _nameKey(name);
  if (key.isEmpty) {
    return null;
  }
  for (final BoardQuote quote in boardQuotes) {
    if (_nameKey(quote.name) == key) {
      return quote;
    }
  }
  return null;
}

String _nameKey(String name) => name.trim().toLowerCase();

int? _id(Object? value) {
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  if (value is String) {
    return int.tryParse(value.trim());
  }
  return null;
}

String _text(Object? value) {
  if (value is String) {
    return value.trim();
  }
  return '';
}

/// One marketplace from the market-prices service.
class PriceMarket {
  const PriceMarket({
    required this.id,
    required this.name,
    required this.region,
    required this.zone,
    required this.woreda,
    required this.locationLevel,
    required this.lat,
    required this.lon,
    this.distanceKm,
  });

  final int id;
  final String name;
  final String region;
  final String zone;
  final String woreda;
  final String locationLevel;
  final double lat;
  final double lon;
  final double? distanceKm;
}

/// Reads `data` market rows. Rows without an id or name are skipped.
List<PriceMarket> marketsFromResponse(Map<String, Object?>? json) {
  if (json == null) {
    return const <PriceMarket>[];
  }
  final Object? data = json['data'];
  if (data is! List) {
    return const <PriceMarket>[];
  }
  final List<PriceMarket> markets = <PriceMarket>[];
  for (final Object? row in data) {
    final PriceMarket? market = _market(row);
    if (market != null) {
      markets.add(market);
    }
  }
  return markets;
}

bool marketPageHasNext(Map<String, Object?>? json) {
  final Object? pagination = json?['pagination'];
  if (pagination is! Map) {
    return false;
  }
  return pagination['hasNext'] == true;
}

List<PriceMarket> mergeMarkets(
  List<PriceMarket> first,
  List<PriceMarket> second,
) {
  final Set<int> seen = <int>{};
  final List<PriceMarket> markets = <PriceMarket>[];
  for (final PriceMarket market in <PriceMarket>[...first, ...second]) {
    if (seen.add(market.id)) {
      markets.add(market);
    }
  }
  return markets;
}

List<BoardMarket> boardMarketsFromPrices(
  List<PriceMarket> markets, {
  bool nearby = false,
}) {
  double? nearestKm;
  if (nearby) {
    for (final PriceMarket market in markets) {
      final double? km = market.distanceKm;
      if (km == null) {
        continue;
      }
      if (nearestKm == null || km < nearestKm) {
        nearestKm = km;
      }
    }
  }
  return <BoardMarket>[
    for (final PriceMarket market in markets)
      boardMarketFromPrice(
        market,
        nearest:
            nearby &&
            market.distanceKm != null &&
            market.distanceKm == nearestKm,
      ),
  ];
}

BoardMarket boardMarketFromPrice(PriceMarket market, {bool nearest = false}) {
  final String line = <String>[
    market.region,
    market.zone,
    market.woreda,
    if (market.distanceKm != null) '${_km(market.distanceKm!)} km',
  ].where((String part) => part.isNotEmpty).join(' · ');
  return BoardMarket(
    id: '${market.id}',
    name: market.name,
    nameAm: market.name,
    regionId: _regionId(market.region),
    line: line,
    lineAm: line,
    km: market.distanceKm?.round() ?? 0,
    nearest: nearest,
  );
}

PriceMarket? _market(Object? row) {
  if (row is! Map) {
    return null;
  }
  final int? id = _id(row['id']);
  final String name = _text(row['name']);
  if (id == null || name.isEmpty) {
    return null;
  }
  final Object? rawDistance = row['distance_km'];
  return PriceMarket(
    id: id,
    name: name,
    region: _text(row['region']),
    zone: _text(row['zone']),
    woreda: _text(row['woreda']),
    locationLevel: _text(row['location_level']),
    lat: _double(row['lat']) ?? 0,
    lon: _double(row['lon']) ?? 0,
    distanceKm: rawDistance == null ? null : _double(rawDistance),
  );
}

double? _double(Object? value) {
  if (value is num) {
    return value.toDouble();
  }
  if (value is String) {
    return double.tryParse(value.trim());
  }
  return null;
}

String _km(double value) {
  if (value == value.roundToDouble()) {
    return value.round().toString();
  }
  return value.toStringAsFixed(1);
}

String _regionId(String region) {
  final String key = region.trim().toLowerCase();
  if (key.contains('oromia')) {
    return 'oromia';
  }
  if (key.contains('amhara')) {
    return 'amhara';
  }
  if (key.contains('sidama')) {
    return 'sidama';
  }
  if (key.contains('addis')) {
    return 'addis';
  }
  return key;
}
