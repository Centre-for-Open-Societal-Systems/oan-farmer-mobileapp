import 'package:flutter/foundation.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_result.dart';

/// One consent from the farmer consent list.
class ListedConsent {
  const ListedConsent({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.active,
  });

  final String id;
  final String title;
  final String subtitle;
  final bool active;
}

/// Farmer-service list of the signed-in farmer's consents.
class ConsentListApi {
  const ConsentListApi(this.client);

  final ApiClient client;

  static const int pageSize = 5;

  Future<ApiResult> list({int page = 1, int size = pageSize}) {
    return _get(<String, String>{'page': '$page', 'size': '$size'});
  }

  /// Follows `has_next`. A failed first page returns null.
  Future<List<ListedConsent>?> loadAll() async {
    final List<ListedConsent> consents = <ListedConsent>[];
    for (int page = 1; page <= 20; page++) {
      final ApiResult result = await list(page: page);
      if (!result.ok) {
        return page == 1 ? null : consents;
      }
      consents.addAll(consentsFromResponse(result.json));
      if (!consentPageHasNext(result.json)) {
        return consents;
      }
    }
    return consents;
  }

  Future<ApiResult> _get(Map<String, String> query) async {
    final String path = ApiEndpoints.consents;
    final String url = '${ApiEndpoints.consentServiceBaseUrl}$path';
    debugPrint('Consent API GET $url query=$query');
    final ApiResult result = await client.get(
      path,
      query: query,
      baseUrl: ApiEndpoints.consentServiceBaseUrl,
    );
    final String detail = result.message == null ? '' : ' ${result.message}';
    debugPrint(
      'Consent API GET $url -> ${result.statusCode} ${result.status.name}$detail\n${result.body}',
    );
    return result;
  }
}

/// Reads `data`. Rows without a display name are skipped.
List<ListedConsent> consentsFromResponse(Map<String, Object?>? json) {
  if (json == null) {
    return const <ListedConsent>[];
  }
  final Object? data = json['data'];
  if (data is! List) {
    return const <ListedConsent>[];
  }
  final List<ListedConsent> consents = <ListedConsent>[];
  for (final Object? row in data) {
    final ListedConsent? consent = _consent(row);
    if (consent != null) {
      consents.add(consent);
    }
  }
  return consents;
}

bool consentPageHasNext(Map<String, Object?>? json) {
  final Object? pagination = json?['pagination'];
  if (pagination is! Map) {
    return false;
  }
  return pagination['has_next'] == true;
}

ListedConsent? _consent(Object? row) {
  if (row is! Map) {
    return null;
  }
  final String title = _first(row, const <String>[
    'name',
    'title',
    'organization_name',
    'organization',
    'org_name',
    'provider_name',
    'provider',
    'purpose',
  ]);
  if (title.isEmpty) {
    return null;
  }
  final String id = _first(row, const <String>['id', 'consent_id', 'uuid']);
  final String status = _first(row, const <String>['status', 'consent_status']);
  final String subtitle = _first(row, const <String>[
    'description',
    'purpose',
    'consent_type',
    'type',
    'status',
  ]);
  return ListedConsent(
    id: id.isEmpty ? title : id,
    title: title,
    subtitle: subtitle,
    active: _active(status),
  );
}

bool _active(String status) {
  final String value = status.toLowerCase();
  if (value.isEmpty) {
    return true;
  }
  return !value.contains('revok') &&
      !value.contains('withdraw') &&
      !value.contains('reject') &&
      !value.contains('expir') &&
      !value.contains('inactive');
}

String _first(Map<dynamic, dynamic> row, List<String> keys) {
  for (final String key in keys) {
    final String text = _text(row[key]);
    if (text.isNotEmpty) {
      return text;
    }
  }
  return '';
}

String _text(Object? value) {
  if (value is String) {
    return value.trim();
  }
  if (value is num) {
    return value.toString();
  }
  return '';
}
