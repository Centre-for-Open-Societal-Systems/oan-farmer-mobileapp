import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:open_agri_net/core/constants/api_endpoints.dart';
import 'package:open_agri_net/core/network/api_client.dart';
import 'package:open_agri_net/core/network/api_result.dart';
import 'package:open_agri_net/features/market/data/market_board.dart';
import 'package:open_agri_net/features/market/data/market_prices_api.dart';

void main() {
  const String payload = '''
{
  "data": [
    {
      "commodity_type": "crop",
      "id": 21,
      "name": "avocado",
      "subcategory": "fruits",
      "unit": "Kilogram"
    },
    {
      "commodity_type": "livestock",
      "id": 11,
      "name": "Cattle",
      "subcategory": "cattle",
      "unit": "Head"
    },
    {
      "commodity_type": "crop",
      "id": 20,
      "name": "White Teff",
      "subcategory": "cereals",
      "unit": "Quintal"
    }
  ],
  "message": "Commodities retrieved successfully",
  "status": "success"
}
''';

  test('list and search use the market-prices commodity routes', () async {
    final _Script script = _Script(body: payload);
    final MarketPricesApi api = MarketPricesApi(
      ApiClient(
        client: script,
        baseUrl: 'https://gateway.test',
        credentials: _Creds(),
      ),
    );

    final List<MarketCommodity> listed = commoditiesFromResponse(
      (await api.listCommodities()).json,
    );
    expect(script.last!.method, 'GET');
    expect(
      script.last!.url.host,
      'farmer-app-service.development.oanstaging.com',
    );
    expect(script.last!.url.path, ApiEndpoints.marketCommodities);
    expect(script.last!.url.queryParameters, <String, String>{
      'page': '1',
      'limit': '100',
    });
    expect(script.last!.headers['authorization'], 'Bearer saved-token');
    expect(listed, hasLength(3));
    expect(listed.first.name, 'avocado');
    expect(listed.first.commodityType, 'crop');
    expect(listed.first.unit, 'Kilogram');
    expect(listed[1].commodityType, 'livestock');

    final List<MarketCommodity> found = commoditiesFromResponse(
      (await api.searchCommodities('avocado')).json,
    );
    expect(script.last!.url.queryParameters, <String, String>{
      'search': 'avocado',
      'limit': '20',
    });
    expect(script.last!.url.queryParameters.containsKey('page'), isFalse);
    expect(found.single.id, 21);
  });

  test('new commodities are appended and known prices stay', () {
    const List<MarketCommodity> commodities = <MarketCommodity>[
      MarketCommodity(
        id: 21,
        name: 'avocado',
        commodityType: 'crop',
        subcategory: 'fruits',
        unit: 'Kilogram',
      ),
      MarketCommodity(
        id: 11,
        name: 'Cattle',
        commodityType: 'livestock',
        subcategory: 'cattle',
        unit: 'Head',
      ),
      MarketCommodity(
        id: 20,
        name: 'White Teff',
        commodityType: 'crop',
        subcategory: 'cereals',
        unit: 'Quintal',
      ),
    ];
    final List<BoardQuote> board = boardWithCommodities(commodities);

    expect(
      board.take(boardQuotes.length).map((BoardQuote quote) => quote.id),
      <String>[for (final BoardQuote quote in boardQuotes) quote.id],
    );
    expect(
      board.where((BoardQuote quote) => quote.name == 'White Teff').single.id,
      'white-teff',
    );
    expect(
      board
          .where((BoardQuote quote) => quote.name == 'White Teff')
          .single
          .amount,
      '7,800',
    );
    expect(board[boardQuotes.length].id, '21');
    expect(board[boardQuotes.length].name, 'avocado');
    expect(board[boardQuotes.length].kind, BoardKind.crop);
    expect(board[boardQuotes.length].group, isNull);
    expect(board[boardQuotes.length].amount, isNull);
    expect(board.last.name, 'Cattle');
    expect(board.last.kind, BoardKind.livestock);
    expect(board.last.unit, 'Head');

    final List<BoardQuote> hits = quotesForCommodities(commodities);
    expect(hits.map((BoardQuote quote) => quote.id), <String>[
      '21',
      '11',
      'white-teff',
    ]);
    expect(hits.last.amount, '7,800');
    expect(cropGroupFor('cereals'), CropGroup.cereal);
    expect(cropGroupFor('vegetables'), CropGroup.vegetable);
  });

  test('crop, livestock, and market routes keep their query strings', () async {
    final _Calls script = _Calls(
      body: '''
{
  "data": [
    {
      "id": 4,
      "lat": 8.4913,
      "location_level": "woreda",
      "lon": 39.2798,
      "name": "Adama Market",
      "region": "Oromia",
      "woreda": "Adama",
      "zone": "East Shewa",
      "distance_km": 0.0
    }
  ],
  "pagination": {"hasNext": false},
  "status": "success"
}
''',
    );
    final MarketPricesApi api = MarketPricesApi(
      ApiClient(
        client: script,
        baseUrl: 'https://gateway.test',
        credentials: _Creds(),
      ),
    );

    await api.listCommodities(type: 'crop');
    expect(script.last!.url.queryParameters, <String, String>{
      'limit': '100',
      'type': 'crop',
    });
    expect(script.last!.url.queryParameters.containsKey('page'), isFalse);

    await api.listCommodities(type: 'livestock');
    expect(script.last!.url.queryParameters['type'], 'livestock');

    final ApiResult listed = await api.listMarkets();
    final List<PriceMarket> markets = marketsFromResponse(listed.json);
    expect(script.last!.url.path, ApiEndpoints.marketMarkets);
    expect(script.last!.url.queryParameters, <String, String>{
      'page': '1',
      'limit': '100',
    });
    expect(markets.single.name, 'Adama Market');
    expect(markets.single.region, 'Oromia');
    expect(markets.single.distanceKm, 0);
    expect(marketPageHasNext(listed.json), isFalse);

    await api.marketsByRegion('Oromia');
    expect(script.last!.url.queryParameters, <String, String>{
      'region': 'Oromia',
      'limit': '20',
    });

    await api.searchMarkets('addis');
    expect(script.last!.url.queryParameters, <String, String>{
      'search': 'addis',
      'limit': '20',
    });

    await api.nearbyMarketsByCoordinates(lat: 9.03, lon: 38.74);
    expect(script.last!.url.path, ApiEndpoints.marketMarketsNearby);
    expect(script.last!.url.queryParameters, <String, String>{
      'lat': '9.03',
      'lon': '38.74',
      'radius_km': '150',
      'limit': '5',
    });

    await api.nearbyMarketsByPlace(
      region: 'Oromia',
      zone: 'East Shewa',
      woreda: 'Adama',
    );
    expect(script.last!.url.queryParameters, <String, String>{
      'region': 'Oromia',
      'zone': 'East Shewa',
      'woreda': 'Adama',
    });

    await api.listMarketplaces();
    expect(script.last!.url.path, ApiEndpoints.marketMarketplaces);
    expect(script.last!.url.queryParameters, <String, String>{'limit': '20'});

    final List<BoardMarket> cards = boardMarketsFromPrices(
      markets,
      nearby: true,
    );
    expect(cards.single.id, '4');
    expect(cards.single.nearest, isTrue);
    expect(cards.single.line, 'Oromia · East Shewa · Adama · 0 km');
  });
}

class _Creds implements ApiCredentials {
  @override
  Future<String?> bearerToken() async => 'saved-token';

  @override
  Future<String?> sessionCookie() async => null;

  @override
  Future<String?> portalCookie() async => null;
}

class _Calls extends http.BaseClient {
  _Calls({required this.body});

  final String body;
  http.Request? last;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    last = request as http.Request;
    return http.StreamedResponse(
      Stream<List<int>>.value(utf8.encode(body)),
      200,
    );
  }
}

class _Script extends http.BaseClient {
  _Script({required this.body});

  final String body;
  http.Request? last;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    last = request as http.Request;
    final bool search = request.url.queryParameters.containsKey('search');
    final String response = search
        ? '{"data":[{"commodity_type":"crop","id":21,"name":"avocado","subcategory":"fruits","unit":"Kilogram"}],"status":"success"}'
        : body;
    return http.StreamedResponse(
      Stream<List<int>>.value(utf8.encode(response)),
      200,
    );
  }
}
