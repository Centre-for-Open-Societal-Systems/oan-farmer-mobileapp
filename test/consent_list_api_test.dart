import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:open_agri_net/core/constants/api_endpoints.dart';
import 'package:open_agri_net/core/network/api_client.dart';
import 'package:open_agri_net/features/consents/data/consent_list_api.dart';

void main() {
  const String empty = '''
{
  "data": [],
  "message": "Success",
  "pagination": {
    "has_next": false,
    "has_prev": false,
    "page": 1,
    "page_size": 5,
    "total_count": 0,
    "total_pages": 1
  },
  "status": "success"
}
''';

  test('consent list uses page and size on the farmer service', () async {
    final _Script script = _Script(body: empty);
    final ConsentListApi api = ConsentListApi(
      ApiClient(
        client: script,
        baseUrl: 'https://gateway.test',
        credentials: _Creds(),
      ),
    );

    final List<ListedConsent>? consents = await api.loadAll();

    expect(script.last!.method, 'GET');
    expect(
      script.last!.url.host,
      'farmer-app-service.development.oanstaging.com',
    );
    expect(script.last!.url.path, ApiEndpoints.consents);
    expect(script.last!.url.queryParameters, <String, String>{
      'page': '1',
      'size': '5',
    });
    expect(script.last!.headers['authorization'], 'Bearer saved-token');
    expect(consents, isEmpty);
    expect(consentPageHasNext(script.json), isFalse);
  });

  test('a named consent row is kept and a blank row is skipped', () {
    final List<ListedConsent> consents = consentsFromResponse(<String, Object?>{
      'data': <Object?>[
        <String, Object?>{
          'id': 'c-1',
          'name': 'Coop Bank of Oromia',
          'status': 'active',
          'purpose': 'Crop data',
        },
        <String, Object?>{'id': 'c-2'},
        <String, Object?>{'name': 'ATA', 'status': 'revoked'},
      ],
    });

    expect(consents, hasLength(2));
    expect(consents.first.id, 'c-1');
    expect(consents.first.title, 'Coop Bank of Oromia');
    expect(consents.first.subtitle, 'Crop data');
    expect(consents.first.active, isTrue);
    expect(consents.last.active, isFalse);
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

class _Script extends http.BaseClient {
  _Script({required this.body});

  final String body;
  http.Request? last;
  Map<String, Object?>? json;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    last = request as http.Request;
    json = (jsonDecode(body) as Map).map(
      (dynamic key, dynamic value) =>
          MapEntry<String, Object?>(key.toString(), value),
    );
    return http.StreamedResponse(
      Stream<List<int>>.value(utf8.encode(body)),
      200,
    );
  }
}
