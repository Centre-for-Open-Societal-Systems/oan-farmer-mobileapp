import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:open_agri_net/core/constants/api_endpoints.dart';
import 'package:open_agri_net/core/network/api_client.dart';
import 'package:open_agri_net/features/grievances/data/grievance_api.dart';
import 'package:open_agri_net/features/grievances/data/grievance_catalog.dart';

void main() {
  test('grievance list follows pages on the grievance host', () async {
    final _Script script = _Script();
    final GrievanceApi api = GrievanceApi(
      ApiClient(client: script, baseUrl: 'https://gateway.test'),
    );

    final items = await api.loadAll();

    expect(script.calls, hasLength(2));
    expect(script.calls.first.method, 'GET');
    expect(
      script.calls.first.url.host,
      'farmer-app-service.development.oanstaging.com',
    );
    expect(script.calls.first.url.path, ApiEndpoints.grievanceTickets);
    expect(script.calls.first.url.queryParameters, <String, String>{
      'page': '1',
      'page_size': '10',
    });
    expect(script.calls.last.url.queryParameters['page'], '2');
    expect(items, hasLength(2));
    expect(items?.first.reference, 'B-005-0001-0');
    expect(items?.first.title, 'Market Access Obstruction');
    expect(items?.first.categoryId, 'Market & Price');
    expect(items?.first.typeId, 'Market Access Obstruction');
    expect(items?.first.statusId, 'closed');
    expect(items?.first.regionId, 'Addis Ababa');
    expect(items?.first.woredaId, 'Wereda 02');
    expect(items?.first.kebele, '2');
    expect(
      items?.first.place,
      '2, Wereda 02, Addis Ketema Subcity, Addis Ababa',
    );
    expect(
      items?.first.description,
      'some issue with the product i bought in market',
    );
    expect(items?.first.filed, '12 Oct 2026');
    expect(items?.last.reference, '2-005-0001-0');
    expect(items?.last.statusId, 'inProgress');
    expect(items?.last.regionId, 'Amhara');
  });

  test('regions load from administrative areas', () async {
    final _RegionScript script = _RegionScript();
    final GrievanceApi api = GrievanceApi(
      ApiClient(client: script, baseUrl: 'https://gateway.test'),
    );

    final List<AdminArea> areas = areasFromResponse((await api.regions()).json);

    expect(script.last!.method, 'GET');
    expect(script.last!.url.host, 'grievance.development.oanstaging.com');
    expect(script.last!.url.path, ApiEndpoints.administrativeAreas);
    expect(script.last!.url.queryParameters, <String, String>{
      'level_name': 'Region',
      'limit': '200',
    });
    expect(areas, hasLength(2));
    expect(areas.first.id, 'ET14');
    expect(areas.first.name, 'Addis Ababa');
    expect(areas.last.id, 'ET04');
    expect(areas.last.name, 'Oromia');
  });

  test('child areas, providers, and submit use the grievance host', () async {
    final _CascadeScript script = _CascadeScript();
    final GrievanceApi api = GrievanceApi(
      ApiClient(client: script, baseUrl: 'https://gateway.test'),
    );

    final List<AdminArea> zones = areasFromResponse(
      (await api.areas(level: 'Zone', parent: 'ET14')).json,
    );
    final List<AdminArea> woredas = areasFromResponse(
      (await api.areas(level: 'Woreda', parent: '1402')).json,
    );
    final List<AdminArea> kebeles = areasFromResponse(
      (await api.areas(level: 'Kebele', parent: '140201')).json,
    );
    final List<ServiceProvider> providers = serviceProvidersFromResponse(
      (await api.providers()).json,
    );
    final ticket = submittedFromResponse(
      (await api.submit(
        grievanceSubmitBody(
          clientSubmissionUuid: 'd0203a1d-42bf-49fc-b590-760f76a5f4d6',
          submissionChannel: 'Web Portal',
          submitterType: 'Cooperative',
          submitterName: 'test representative',
          countryCode: '+251',
          phoneNumber: '918278364',
          contactEmail: 'harpreetoan@gmail.com',
          administrativeArea: '140201102001',
          administrativeUnit: '1',
          serviceCategory: 'Schemes',
          grievanceType: 'GTYPE-00972',
          description: 'testing',
          desiredOutcome: 'refund',
          consent: true,
          anonymous: true,
          serviceProviderId: 'SP-00720',
        ),
      )).json,
    );

    expect(script.calls[0].url.host, 'grievance.development.oanstaging.com');
    expect(script.calls[0].url.queryParameters, <String, String>{
      'level_name': 'Zone',
      'limit': '200',
      'parent': 'ET14',
    });
    expect(zones.single.id, '1402');
    expect(zones.single.name, 'Addis Ketema Subcity');
    expect(script.calls[1].url.queryParameters['level_name'], 'Woreda');
    expect(script.calls[1].url.queryParameters['parent'], '1402');
    expect(woredas.first.name, 'Wereda 01');
    expect(script.calls[2].url.queryParameters['level_name'], 'Kebele');
    expect(script.calls[2].url.queryParameters['parent'], '140201');
    expect(kebeles.single.id, '140201102001');
    expect(kebeles.single.name, '1');
    expect(script.calls[3].method, 'GET');
    expect(script.calls[3].url.path, ApiEndpoints.serviceProviders);
    expect(script.calls[3].url.queryParameters, <String, String>{
      'page_size': '20',
      'page': '1',
    });
    expect(providers.single.id, 'SP-00720');
    expect(providers.single.name, 'Agricultural Capital Bank');
    expect(providers.single.type, 'Bank');
    expect(providers.single.area, 'Addis Ababa');
    expect(providers.single.subtitle, 'Bank · Addis Ababa');
    expect(script.calls[4].method, 'POST');
    expect(script.calls[4].url.path, ApiEndpoints.grievances);
    expect(script.calls[4].url.host, 'grievance.development.oanstaging.com');
    final http.MultipartRequest posted =
        script.calls[4] as http.MultipartRequest;
    expect(posted.fields['service_category'], 'Schemes');
    expect(posted.fields['grievance_type'], 'GTYPE-00972');
    expect(posted.fields['associated_service_provider'], 'SP-00720');
    expect(posted.fields['administrative_area'], '140201102001');
    expect(posted.fields['administrative_unit'], '1');
    expect(posted.fields['country_code'], '+251');
    expect(posted.fields['phone_number'], '918278364');
    expect(posted.fields['consent_given'], '1');
    expect(posted.fields['is_anonymous'], '1');
    expect(ticket?.ticket, 'B-004-0003-0');
    expect(ticket?.message, 'Grievance submitted successfully');
  });

  test('service providers keep type and skip a placeholder region', () {
    final List<ServiceProvider> providers = serviceProvidersFromResponse(
      <String, Object?>{
        'status': 'success',
        'data': <String, Object?>{
          'items': <Object?>[
            <String, Object?>{
              'id': 'SP-00712',
              'name': 'Federal Farm Credit Bank',
              'type': 'Bank',
              'area': null,
              'registered_region': 'region',
            },
          ],
        },
      },
    );

    expect(providers.single.area, isEmpty);
    expect(providers.single.subtitle, 'Bank');
    expect(
      serviceProvidersHaveNext(<String, Object?>{
        'data': <String, Object?>{
          'pagination': <String, Object?>{'has_next': false},
        },
      }),
      isFalse,
    );
  });

  test('track loads the ticket timeline', () async {
    final _TrackScript script = _TrackScript();
    final GrievanceApi api = GrievanceApi(
      ApiClient(client: script, baseUrl: 'https://gateway.test'),
    );

    final GrievanceRecord? item = grievanceFromTimeline(
      (await api.timeline('B-SYS-0001-0')).json,
    );

    expect(script.last!.method, 'GET');
    expect(
      script.last!.url.host,
      'farmer-app-service.development.oanstaging.com',
    );
    expect(
      script.last!.url.path,
      ApiEndpoints.grievanceTimeline('B-SYS-0001-0'),
    );
    expect(item?.reference, 'B-SYS-0001-0');
    expect(item?.title, 'Other');
    expect(item?.categoryId, 'Other');
    expect(item?.statusId, 'inProgress');
    expect(item?.regionId, 'Addis Ababa');
    expect(item?.woredaId, 'Addis Ketema Sub City');
    expect(item?.place, 'Addis Ketema Sub City, Addis Ababa');
    expect(item?.description, 'Postman: irrigation canal blocked');
    expect(item?.filed, '25 Nov 2026');
    expect(item?.notes.single.text, 'Postman: irrigation canal blocked');
  });

  test('options and submit follow the grievance service contract', () async {
    final _OptionsScript script = _OptionsScript();
    final GrievanceApi api = GrievanceApi(
      ApiClient(client: script, baseUrl: 'https://gateway.test'),
    );

    final GrievanceOptions? options = optionsFromResponse(
      (await api.options()).json,
    );
    final Map<String, Object?> body = grievanceSubmitBody(
      clientSubmissionUuid: 'b9fbe003-eb76-40a4-b69d-dcdbfc3579de',
      submissionChannel: options!.mobileChannel,
      submitterType: 'Cooperative',
      submitterName: 'test representative',
      countryCode: '+251',
      phoneNumber: '918278364',
      contactEmail: 'harpreetoan@gmail.com',
      administrativeArea: '140201102001',
      administrativeUnit: '1',
      serviceCategory: options.categories.first.name,
      grievanceType: options.typesFor('C07').first.id,
      description: 'Postman: irrigation canal blocked',
      desiredOutcome: 'refund',
      consent: true,
      anonymous: false,
      serviceProviderId: 'SP-00720',
    );
    final ticket = submittedFromResponse((await api.submit(body)).json);

    expect(script.calls.first.method, 'GET');
    expect(script.calls.first.url.host, 'grievance.development.oanstaging.com');
    expect(script.calls.first.url.path, ApiEndpoints.grievanceOptions);
    expect(options.categories.first.name, 'Irrigation and water');
    expect(options.typesFor('C07').single.name, 'Canals and waterways');
    expect(options.minDescriptionLength, 20);
    expect(options.mobileChannel, 'Mobile App');
    expect(body['grievance_type'], 'C07-02');
    expect(body['service_category'], 'Irrigation and water');
    expect(script.calls.last.method, 'POST');
    expect(script.calls.last.url.path, ApiEndpoints.grievances);
    expect(script.calls.last.url.host, 'grievance.development.oanstaging.com');
    expect(ticket?.ticket, 'B-SYS-0001-0');
    expect(ticket?.message, 'Grievance submitted successfully');
  });
}

class _TrackScript extends http.BaseClient {
  http.Request? last;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    last = request as http.Request;
    return http.StreamedResponse(
      Stream<List<int>>.value(utf8.encode(_tracked)),
      200,
    );
  }
}

const String _tracked = '''
{
  "data": {
    "administrative_area": "woreda-ET140108",
    "administrative_hierarchy": {
      "region": "Addis Ababa",
      "region_id": "region-ET14",
      "woreda": "Addis Ketema Sub City",
      "woreda_id": "woreda-ET140108",
      "zone": "Addis Ababa",
      "zone_id": "zone-ET1401"
    },
    "description": "Postman: irrigation canal blocked",
    "grievance_type_name": "Other",
    "location": "Addis Ketema Sub City, Addis Ababa",
    "service_category": "Other",
    "sla": { "sla_start_at": "2026-11-25T07:46:34.236489Z" },
    "status": "In Progress",
    "ticket_number": "B-SYS-0001-0",
    "timeline": [
      {
        "author_name": "Aster Berhanu",
        "body": "Postman: irrigation canal blocked",
        "created_on": "2026-11-25T07:46:34.342003Z",
        "entry_type": "submission",
        "is_internal": false
      }
    ]
  },
  "message": "Timeline retrieved successfully",
  "status": "success"
}
''';

class _OptionsScript extends http.BaseClient {
  final List<http.BaseRequest> calls = <http.BaseRequest>[];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    calls.add(request);
    final String body = request.url.path.endsWith('/options')
        ? _options
        : _submittedTicket;
    return http.StreamedResponse(
      Stream<List<int>>.value(utf8.encode(body)),
      200,
    );
  }
}

const String _options = '''
{
  "data": {
    "grievance_types": [
      {
        "grievance_type_id": "C07-02",
        "service_category": "Irrigation and water",
        "type_name": "Canals and waterways"
      }
    ],
    "min_description_length": 20,
    "service_categories": [
      {"category_name": "Irrigation and water", "code": "C07", "sort_order": 7}
    ],
    "submission_channels": [
      "Development Agent Assisted",
      "IVR Helpline",
      "Mobile App",
      "Mobile Call",
      "Web Portal"
    ]
  },
  "message": "Options fetched successfully",
  "status": "success"
}
''';

const String _submittedTicket = '''
{
  "data": {
    "status": "Submitted",
    "ticket_number": "B-SYS-0001-0"
  },
  "message": "Grievance submitted successfully",
  "status": "success"
}
''';

class _CascadeScript extends http.BaseClient {
  final List<http.BaseRequest> calls = <http.BaseRequest>[];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    calls.add(request);
    final String path = request.url.path;
    final String level = request.url.queryParameters['level_name'] ?? '';
    final String body = switch (level) {
      'Zone' => _zones,
      'Woreda' => _woredas,
      'Kebele' => _kebeles,
      _ => path.endsWith('grievances') ? _submitted : _providers,
    };
    return http.StreamedResponse(
      Stream<List<int>>.value(utf8.encode(body)),
      200,
    );
  }
}

const String _zones = '''
{
  "data": {
    "areas": [
      {"area_id": "1402", "area_name": "Addis Ketema Subcity"}
    ]
  },
  "status": "success"
}
''';

const String _woredas = '''
{
  "data": {
    "areas": [
      {"area_id": "140201", "area_name": "Wereda 01"},
      {"area_id": "140202", "area_name": "Wereda 02"}
    ]
  },
  "status": "success"
}
''';

const String _kebeles = '''
{
  "data": {
    "areas": [
      {"area_id": "140201102001", "area_name": "1"}
    ]
  },
  "status": "success"
}
''';

const String _providers = '''
{
  "data": {
    "items": [
      {
        "area": {
          "id": "ET14",
          "name": "Addis Ababa",
          "path_label": "Addis Ababa"
        },
        "id": "SP-00720",
        "name": "Agricultural Capital Bank",
        "registered_region": "Addis Ababa",
        "type": "Bank"
      }
    ],
    "pagination": {"has_next": false, "page": 1, "page_size": 20, "total_count": 1}
  },
  "message": "Service providers retrieved",
  "status": "success"
}
''';

const String _submitted = '''
{
  "data": {
    "status": "Submitted",
    "ticket_number": "B-004-0003-0"
  },
  "message": "Grievance submitted successfully",
  "status": "success"
}
''';

class _Script extends http.BaseClient {
  final List<http.Request> calls = <http.Request>[];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final http.Request sent = request as http.Request;
    calls.add(sent);
    final String body = calls.length == 1 ? _page1 : _page2;
    return http.StreamedResponse(
      Stream<List<int>>.value(utf8.encode(body)),
      200,
    );
  }
}

class _RegionScript extends http.BaseClient {
  http.Request? last;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    last = request as http.Request;
    return http.StreamedResponse(
      Stream<List<int>>.value(utf8.encode(_regions)),
      200,
    );
  }
}

const String _regions = '''
{
  "data": {
    "areas": [
      {
        "area_id": "ET14",
        "area_name": "Addis Ababa",
        "level_name": "Region"
      },
      {
        "area_id": "ET04",
        "area_name": "Oromia",
        "level_name": "Region"
      }
    ],
    "level_name": "Region"
  },
  "status": "success"
}
''';

const String _page1 = '''
{
  "data": {
    "items": [
      {
        "administrative_hierarchy": {
          "kebele": "2",
          "region": "Addis Ababa",
          "woreda": "Wereda 02",
          "zone": "Addis Ketema Subcity"
        },
        "description": "some issue with the product i bought in market",
        "grievance_type_name": "Market Access Obstruction",
        "location": "2, Wereda 02, Addis Ketema Subcity, Addis Ababa",
        "service_category": "Market & Price",
        "status": "Closed",
        "submitted_on": "2026-10-12 09:11:31.256568",
        "ticket_number": "B-005-0001-0",
        "updated_at": "2026-10-12 09:27:56.429766"
      }
    ],
    "pagination": { "has_next": true, "page": 1, "page_size": 10 }
  },
  "status": "success"
}
''';

const String _page2 = '''
{
  "data": {
    "items": [
      {
        "administrative_hierarchy": {
          "region": "Amhara",
          "woreda": "Addis Kidame town",
          "zone": "Awi"
        },
        "description": "i am having some issue with market",
        "grievance_type_name": "Market Access Obstruction",
        "location": "Addis Kidame town, Awi, Amhara",
        "service_category": "Market & Price",
        "status": "In Progress",
        "submitted_on": "2026-10-12 09:16:16.037781",
        "ticket_number": "2-005-0001-0",
        "updated_at": "2026-10-23 14:02:11.453858"
      }
    ],
    "pagination": { "has_next": false, "page": 2, "page_size": 10 }
  },
  "status": "success"
}
''';
