import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:open_agri_net/app/providers.dart';
import 'package:open_agri_net/core/constants/api_endpoints.dart';
import 'package:open_agri_net/core/database/app_database.dart';
import 'package:open_agri_net/core/network/api_client.dart';
import 'package:open_agri_net/core/sync/connectivity_port.dart';
import 'package:open_agri_net/features/auth/application/auth_providers.dart';
import 'package:open_agri_net/features/credit/application/loan_offers.dart';
import 'package:open_agri_net/features/credit/data/catalog_api.dart';
import 'package:open_agri_net/features/credit/data/credit_catalog.dart';

const String _payload = '''
{
  "data": {
    "products": [
      {
        "bank": "PB-0308",
        "bank_name": "coopbank",
        "category": "smallholder-short-term-loan",
        "is_saved": true,
        "max_amount": 10000.0,
        "max_interest_rate": 12.0,
        "min_amount": 1.0,
        "min_interest_rate": 1.0,
        "name": "PROD-PB-0308-00315",
        "product_name": "Agricultue Loan Products",
        "status": "Active",
        "tenure_months": 12
      },
      {
        "bank": "PB-0170",
        "bank_name": "legel entity",
        "category": "input-scheme",
        "is_saved": false,
        "max_amount": 1111.0,
        "max_interest_rate": 12.0,
        "min_amount": 1.0,
        "min_interest_rate": 1.0,
        "name": "PROD-PB-0170-00177",
        "product_name": "input scheme loan product",
        "status": "Active",
        "tenure_months": 1
      }
    ]
  },
  "message": "Catalog retrieved successfully",
  "status": "success"
}
''';

void main() {
  test('catalog products use the loan offer fields', () async {
    final _Script script = _Script();
    final CatalogApi api = CatalogApi(
      ApiClient(
        client: script,
        baseUrl: 'https://example.test',
        credentials: _Creds(),
      ),
    );

    final List<LoanProduct> products = productsFromResponse(
      (await api.products()).json,
    );

    expect(script.last!.method, 'GET');
    expect(script.last!.url.host, 'a2c.development.oanstaging.com');
    expect(script.last!.url.path, '/api/proxy/v1/catalog/products');
    expect(script.last!.url.queryParameters, <String, String>{
      'sort_by': 'product_name',
      'limit': '10',
      'start': '0',
    });
    expect(script.last!.headers['authorization'], 'Bearer saved-token');
    expect(products, hasLength(2));
    expect(products.first.id, 'PROD-PB-0308-00315');
    expect(products.first.name, 'Agricultue Loan Products');
    expect(products.first.offerLine, '1–10,000 ETB · 1–12% APR · 12 months');
    expect(products.first.categoryId, 'smallholder-short-term-loan');
    expect(products.last.categoryId, 'input');
    expect(products.last.tenure, '1 month');
    expect(products.last.offerLine, '1–1,111 ETB · 1–12% APR · 1 month');
  });

  test('catalog products follow has_next', () async {
    final _Pages script = _Pages();
    final CatalogApi api = CatalogApi(
      ApiClient(client: script, baseUrl: 'https://example.test'),
    );

    final List<LoanProduct> products = productsFromResponse(
      (await api.products()).json,
    );

    expect(script.calls, hasLength(2));
    expect(script.calls.first.url.queryParameters['start'], '0');
    expect(script.calls.last.url.queryParameters['start'], '10');
    expect(script.calls.last.url.queryParameters['sort_by'], 'product_name');
    expect(products.map((LoanProduct product) => product.name), <String>[
      'Agricultue Loan Products',
      'input scheme loan product',
    ]);
  });

  test('a refused proxy catalog falls back to the gateway catalog', () async {
    final _Split script = _Split();
    final CatalogApi api = CatalogApi(
      ApiClient(
        client: script,
        baseUrl: 'https://example.test',
        credentials: _Creds(),
      ),
    );

    final List<LoanProduct> products = productsFromResponse(
      (await api.products()).json,
    );

    expect(script.calls, hasLength(2));
    expect(script.calls.first.url.host, 'a2c.development.oanstaging.com');
    expect(script.calls.first.url.path, ApiEndpoints.proxyCatalogProducts);
    expect(script.calls.first.url.queryParameters['sort_by'], 'product_name');
    expect(script.calls.last.url.path, ApiEndpoints.catalogProducts);
    expect(script.calls.last.url.host, 'example.test');
    expect(script.calls.last.headers['authorization'], 'Bearer saved-token');
    expect(products, hasLength(2));
    expect(products.first.name, 'Agricultue Loan Products');
  });

  test('bank product detail reads one product', () async {
    final _Script script = _Script(body: _detail);
    final CatalogApi api = CatalogApi(
      ApiClient(client: script, baseUrl: 'https://example.test'),
    );

    final LoanProduct? product = productFromDetail(
      (await api.product('PROD-PB-0068-00350')).json,
    );

    expect(script.last!.method, 'GET');
    expect(script.last!.url.host, 'a2c.development.oanstaging.com');
    expect(
      script.last!.url.path,
      ApiEndpoints.bankProduct('PROD-PB-0068-00350'),
    );
    expect(product?.id, 'PROD-PB-0068-00350');
    expect(product?.name, 'AgVance Loan Product');
    expect(product?.bank, 'PB-0068');
    expect(product?.minAmount, 10000);
    expect(product?.maxAmount, 100000);
    expect(product?.description, 'Multi-purpose agricultural loan.');
    expect(product?.amount, '10,000–100,000');
    expect(product?.interest, '9–14% p.a.');
    expect(product?.tenure, '12 months');
    expect(product?.registries, isEmpty);
  });

  test('bank product detail reads registry attributes', () async {
    final _Script script = _Script(body: _detailWithRegistries);
    final CatalogApi api = CatalogApi(
      ApiClient(client: script, baseUrl: 'https://example.test'),
    );

    final LoanProduct? product = productFromDetail(
      (await api.product('PROD-PB-0068-00076')).json,
    );

    expect(product?.id, 'PROD-PB-0068-00076');
    expect(product?.name, 'Agricultural Development Loan');
    expect(product?.amount, '25,000–100,000');
    expect(product?.interest, '9–12% p.a.');
    expect(product?.tenure, '12 months');
    expect(product?.categoryId, 'input');
    expect(product?.hasCropRegistry, isTrue);
    expect(product?.hasLandRegistry, isTrue);
  });

  test(
    'an online phone loads catalog offers without the sample list',
    () async {
      final AppDatabase database = AppDatabase.memory();
      addTearDown(database.close);
      final ProviderContainer container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          connectivityPortProvider.overrideWithValue(_Link(true)),
          apiClientProvider.overrideWithValue(
            ApiClient(client: _Script(), baseUrl: 'https://example.test'),
          ),
        ],
      );
      addTearDown(container.dispose);

      expect(container.read(loanOffersProvider), isEmpty);
      expect(container.read(loanOffersProvider.notifier).loading, isTrue);
      await container.read(loanOffersProvider.notifier).refresh();

      final List<LoanProduct> offers = container.read(loanOffersProvider);
      expect(offers.first.name, 'Agricultue Loan Products');
      expect(loanById('PROD-PB-0170-00177')?.name, 'input scheme loan product');
      expect(loanById('seed')?.name, 'CBE Smallholder Seed Loan');
    },
  );
}

class _Link implements ConnectivityPort {
  _Link(this.online);

  final bool online;

  @override
  Future<bool> get isOnline async => online;

  @override
  Stream<bool> get onStatusChanged => const Stream<bool>.empty();
}

class _Creds implements ApiCredentials {
  @override
  Future<String?> bearerToken() async => 'saved-token';

  @override
  Future<String?> sessionCookie() async => null;

  @override
  Future<String?> portalCookie() async => null;
}

class _Split extends http.BaseClient {
  final List<http.Request> calls = <http.Request>[];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final http.Request sent = request as http.Request;
    calls.add(sent);
    final bool proxy = sent.url.path == ApiEndpoints.proxyCatalogProducts;
    return http.StreamedResponse(
      Stream<List<int>>.value(
        utf8.encode(
          proxy ? '{"message":"Missing Authorization Header"}' : _payload,
        ),
      ),
      proxy ? 401 : 200,
    );
  }
}

class _Pages extends http.BaseClient {
  final List<http.Request> calls = <http.Request>[];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final http.Request sent = request as http.Request;
    calls.add(sent);
    final bool first = sent.url.queryParameters['start'] == '0';
    final String body = jsonEncode(<String, Object?>{
      'data': <String, Object?>{
        'products': <Map<String, Object?>>[
          first
              ? <String, Object?>{
                  'category': 'smallholder-short-term-loan',
                  'max_amount': 10000,
                  'max_interest_rate': 12,
                  'min_amount': 1,
                  'min_interest_rate': 1,
                  'name': 'PROD-PB-0308-00315',
                  'product_name': 'Agricultue Loan Products',
                  'status': 'Active',
                  'tenure_months': 12,
                }
              : <String, Object?>{
                  'category': 'input-scheme',
                  'max_amount': 1111,
                  'max_interest_rate': 12,
                  'min_amount': 1,
                  'min_interest_rate': 1,
                  'name': 'PROD-PB-0170-00177',
                  'product_name': 'input scheme loan product',
                  'status': 'Active',
                  'tenure_months': 1,
                },
        ],
      },
      'pagination': <String, Object?>{'has_next': first},
      'status': 'success',
    });
    return http.StreamedResponse(
      Stream<List<int>>.value(utf8.encode(body)),
      200,
    );
  }
}

class _Script extends http.BaseClient {
  _Script({this.body = _payload});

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

const String _detailWithRegistries = '''
{
    "data": {
        "product": {
            "attributes": {
                "crop-registry": [
                    "crop-registry"
                ],
                "land-registry": [
                    "land-registry"
                ]
            },
            "bank": "PB-0068",
            "categories": [
                "input-loan-seeds-and-agrochemicals"
            ],
            "description": "Comprehensive agricultural loan designed to fund cultivation expenses, farm infrastructure, and farm improvements.",
            "max_amount": 100000.0,
            "max_interest_rate": 12.0,
            "min_amount": 25000.0,
            "min_interest_rate": 9.0,
            "name": "PROD-PB-0068-00076",
            "product_name": "Agricultural Development Loan",
            "status": "Active",
            "tenure_months": 12
        }
    },
    "status": "success"
}
''';

const String _detail = '''
{
  "data": {
    "product": {
      "bank": "PB-0068",
      "categories": [],
      "description": "Multi-purpose agricultural loan.",
      "max_amount": 100000.0,
      "max_interest_rate": 14.0,
      "min_amount": 10000.0,
      "min_interest_rate": 9.0,
      "name": "PROD-PB-0068-00350",
      "product_name": "AgVance Loan Product",
      "status": "Active",
      "tenure_months": 12
    }
  },
  "status": "success"
}
''';
