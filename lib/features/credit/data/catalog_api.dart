import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_result.dart';
import 'credit_catalog.dart';

/// Gateway catalog of loan products.
class CatalogApi {
  const CatalogApi(this.client);

  final ApiClient client;

  /// Pages of `GET /api/proxy/v1/catalog/products?sort_by=product_name&limit=10&start=0`.
  Future<ApiResult> products({int limit = 10}) async {
    final List<Object?> rows = <Object?>[];
    ApiResult? failed;
    for (int page = 0; page < 20; page++) {
      final ApiResult result = await client.get(
        ApiEndpoints.proxyCatalogProducts,
        query: <String, String>{
          'sort_by': 'product_name',
          'limit': '$limit',
          'start': '${page * limit}',
        },
        baseUrl: ApiEndpoints.catalogBaseUrl,
      );
      if (!result.ok) {
        failed ??= result;
        break;
      }
      final List<Object?> pageRows = _productRows(result.json);
      rows.addAll(pageRows);
      if (pageRows.isEmpty || !catalogHasNext(result.json)) {
        break;
      }
    }
    if (rows.isNotEmpty) {
      return ApiResult(
        statusCode: 200,
        status: ApiStatus.success,
        json: <String, Object?>{
          'data': <String, Object?>{'products': rows},
        },
      );
    }
    if (failed != null) {
      return client.get(
        ApiEndpoints.catalogProducts,
        query: const <String, String>{'limit': '20', 'start': '0'},
      );
    }
    return const ApiResult(
      statusCode: 200,
      status: ApiStatus.success,
      json: <String, Object?>{
        'data': <String, Object?>{'products': <Object?>[]},
      },
    );
  }

  Future<ApiResult> product(String productId) {
    return client.get(
      ApiEndpoints.bankProduct(productId),
      baseUrl: ApiEndpoints.catalogBaseUrl,
    );
  }
}

/// `data.product` from the bank product detail call.
LoanProduct? productFromDetail(Map<String, Object?>? json) {
  if (json == null) {
    return null;
  }
  final Object? data = json['data'];
  if (data is! Map) {
    return null;
  }
  return _product(data['product']);
}

/// `pagination.has_next` from the catalog payload.
bool catalogHasNext(Map<String, Object?>? json) {
  final Object? pagination = json?['pagination'];
  if (pagination is! Map) {
    return false;
  }
  return pagination['has_next'] == true;
}

List<Object?> _productRows(Map<String, Object?>? json) {
  if (json == null) {
    return const <Object?>[];
  }
  final Object? data = json['data'];
  if (data is! Map) {
    return const <Object?>[];
  }
  final Object? rows = data['products'];
  if (rows is! List) {
    return const <Object?>[];
  }
  return rows;
}

/// Reads `data.products`. Rows without a name are skipped.
List<LoanProduct> productsFromResponse(Map<String, Object?>? json) {
  if (json == null) {
    return const <LoanProduct>[];
  }
  final Object? data = json['data'];
  if (data is! Map) {
    return const <LoanProduct>[];
  }
  final Object? rows = data['products'];
  if (rows is! List) {
    return const <LoanProduct>[];
  }
  final List<LoanProduct> products = <LoanProduct>[];
  for (final Object? row in rows) {
    final LoanProduct? product = _product(row);
    if (product != null) {
      products.add(product);
    }
  }
  return products;
}

LoanProduct? _product(Object? row) {
  if (row is! Map) {
    return null;
  }
  final String status = _text(row['status']);
  if (status.isNotEmpty && status.toLowerCase() != 'active') {
    return null;
  }
  final String id = _text(row['name']);
  final String name = _text(row['product_name']);
  if (id.isEmpty || name.isEmpty) {
    return null;
  }
  final num minAmount = _number(row['min_amount']);
  final num maxAmount = _number(row['max_amount']);
  final num minRate = _number(row['min_interest_rate']);
  final num maxRate = _number(row['max_interest_rate']);
  final int months = _number(row['tenure_months']).round();
  final String amount = _span(_grouped(minAmount), _grouped(maxAmount));
  final String rate = _span(_plain(minRate), _plain(maxRate));
  return LoanProduct(
    id: id,
    name: name,
    shortName: name,
    categoryId: _category(_categoryRaw(row)),
    amount: amount,
    apr: '$rate% APR',
    interest: '$rate% p.a.',
    tenure: months == 1 ? '1 month' : '$months months',
    needsIncomeConsent: false,
    bank: _text(row['bank']),
    minAmount: minAmount,
    maxAmount: maxAmount,
    description: _text(row['description']),
    status: status.isEmpty ? 'Active' : status,
    registries: _registries(row['attributes']),
  );
}

String _categoryRaw(Map<dynamic, dynamic> row) {
  final String category = _text(row['category']);
  if (category.isNotEmpty) {
    return category;
  }
  final Object? categories = row['categories'];
  if (categories is List) {
    for (final Object? item in categories) {
      final String value = _text(item);
      if (value.isNotEmpty) {
        return value;
      }
    }
  }
  return '';
}

List<String> _registries(Object? attributes) {
  if (attributes is! Map) {
    return const <String>[];
  }
  final List<String> registries = <String>[];
  if (_hasRegistry(attributes, 'crop-registry')) {
    registries.add('crop-registry');
  }
  if (_hasRegistry(attributes, 'land-registry')) {
    registries.add('land-registry');
  }
  return registries;
}

bool _hasRegistry(Map<dynamic, dynamic> attributes, String key) {
  if (!attributes.containsKey(key)) {
    return false;
  }
  final Object? value = attributes[key];
  if (value == null) {
    return false;
  }
  if (value is List) {
    return value.isNotEmpty;
  }
  if (value is String) {
    return value.trim().isNotEmpty;
  }
  return true;
}

String _category(String raw) {
  final String value = raw.toLowerCase();
  if (value.contains('livestock')) {
    return 'livestock';
  }
  if (value.contains('input')) {
    return 'input';
  }
  if (value.contains('seed')) {
    return 'seed';
  }
  return value.isEmpty ? 'other' : value;
}

String _span(String min, String max) {
  if (min == max) {
    return min;
  }
  return '$min–$max';
}

String _grouped(num value) {
  final bool whole = value == value.roundToDouble();
  final String digits = whole
      ? value.round().abs().toString()
      : value.abs().toString();
  final int dot = digits.indexOf('.');
  final String wholeDigits = dot < 0 ? digits : digits.substring(0, dot);
  final String fraction = dot < 0 ? '' : digits.substring(dot);
  final StringBuffer out = StringBuffer();
  for (int index = 0; index < wholeDigits.length; index++) {
    final int remaining = wholeDigits.length - index;
    if (index > 0 && remaining % 3 == 0) {
      out.write(',');
    }
    out.write(wholeDigits[index]);
  }
  out.write(fraction);
  if (value < 0) {
    return '-${out.toString()}';
  }
  return out.toString();
}

String _plain(num value) {
  if (value == value.roundToDouble()) {
    return value.round().toString();
  }
  return value.toString();
}

String _text(Object? value) {
  if (value is String) {
    return value.trim();
  }
  return '';
}

num _number(Object? value) {
  if (value is num) {
    return value;
  }
  if (value is String) {
    return num.tryParse(value.trim()) ?? 0;
  }
  return 0;
}
