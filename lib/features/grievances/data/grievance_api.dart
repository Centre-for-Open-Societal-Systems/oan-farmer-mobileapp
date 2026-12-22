import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_result.dart';
import 'grievance_catalog.dart';

/// Grievance tickets from the grievance proxy.
class GrievanceApi {
  const GrievanceApi(this.client);

  final ApiClient client;

  static const int pageSize = 10;

  Future<ApiResult> regions() {
    return areas(level: 'Region');
  }

  Future<ApiResult> areas({required String level, String? parent}) {
    return _call(
      'GET',
      ApiEndpoints.administrativeAreas,
      query: <String, String>{
        'level_name': level,
        'limit': '200',
        if (parent != null && parent.isNotEmpty) 'parent': parent,
      },
      baseUrl: ApiEndpoints.grievanceBaseUrl,
    );
  }

  Future<ApiResult> providers({int page = 1}) {
    return _call(
      'GET',
      ApiEndpoints.serviceProviders,
      query: <String, String>{'page_size': '20', 'page': '$page'},
      baseUrl: ApiEndpoints.grievanceBaseUrl,
    );
  }

  Future<ApiResult> options() {
    return _call(
      'GET',
      ApiEndpoints.grievanceOptions,
      baseUrl: ApiEndpoints.grievanceBaseUrl,
    );
  }

  Future<ApiResult> submit(
    Map<String, Object?> body, {
    List<({String name, List<int> bytes})> files =
        const <({String name, List<int> bytes})>[],
  }) {
    return client.postForm(
      ApiEndpoints.grievances,
      fields: <String, String>{
        for (final MapEntry<String, Object?> entry in body.entries)
          if (entry.value != null && '${entry.value}'.trim().isNotEmpty)
            entry.key: '${entry.value}',
      },
      fileField: 'file',
      files: files,
      baseUrl: ApiEndpoints.grievanceBaseUrl,
    );
  }

  Future<ApiResult> timeline(String ticket) {
    return _call(
      'GET',
      ApiEndpoints.grievanceTimeline(ticket),
      baseUrl: ApiEndpoints.grievanceServiceBaseUrl,
    );
  }

  Future<ApiResult> refresh() {
    return _call(
      'POST',
      ApiEndpoints.authRefresh,
      baseUrl: ApiEndpoints.consentBaseUrl,
    );
  }

  Future<ApiResult> page(int page) {
    return _call(
      'GET',
      ApiEndpoints.grievanceTickets,
      query: <String, String>{'page': '$page', 'page_size': '$pageSize'},
      baseUrl: ApiEndpoints.grievanceServiceBaseUrl,
    );
  }

  Future<ApiResult> search(String reference) {
    return _call(
      'GET',
      ApiEndpoints.grievanceTickets,
      query: <String, String>{
        'page': '1',
        'page_size': '$pageSize',
        'search': reference,
      },
      baseUrl: ApiEndpoints.grievanceServiceBaseUrl,
    );
  }

  /// Every grievance request goes through here.
  Future<ApiResult> _call(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
    String? baseUrl,
  }) {
    return client.send(
      method: method,
      path: path,
      query: query,
      body: body,
      baseUrl: baseUrl,
    );
  }

  /// Follows `has_next` so the list is not limited to the first page.
  Future<List<GrievanceRecord>?> loadAll() async {
    final List<GrievanceRecord> items = <GrievanceRecord>[];
    for (int page = 1; page <= 20; page++) {
      final ApiResult result = await this.page(page);
      final GrievancePage? parsed = grievancesFromResponse(result.json);
      if (!result.ok || parsed == null) {
        return page == 1 ? null : items;
      }
      items.addAll(parsed.items);
      if (!parsed.hasNext) {
        return items;
      }
    }
    return items;
  }
}

class AdminArea {
  const AdminArea({required this.id, required this.name});

  final String id;
  final String name;
}

/// `data.areas` for a region, zone, woreda, or kebele list.
List<AdminArea> areasFromResponse(Map<String, Object?>? json) {
  if (json == null) {
    return const <AdminArea>[];
  }
  final Object? status = json['status'];
  if (status is String &&
      status.trim().isNotEmpty &&
      status.trim().toLowerCase() != 'success') {
    return const <AdminArea>[];
  }
  final Map<String, Object?>? data = _map(json['data']);
  final Object? raw = data?['areas'];
  if (raw is! List) {
    return const <AdminArea>[];
  }
  return <AdminArea>[
    for (final Object? item in raw)
      if (_map(item) case final Map<String, Object?> area)
        if (_text(area['area_id']).isNotEmpty &&
            _text(area['area_name']).isNotEmpty)
          AdminArea(id: _text(area['area_id']), name: _text(area['area_name'])),
  ];
}

class ServiceProvider {
  const ServiceProvider({
    required this.id,
    required this.name,
    this.type = '',
    this.area = '',
  });

  final String id;
  final String name;
  final String type;
  final String area;

  /// `Bank · Addis Ababa` when both parts are present.
  String get subtitle {
    if (type.isNotEmpty && area.isNotEmpty) {
      return '$type · $area';
    }
    if (type.isNotEmpty) {
      return type;
    }
    return area;
  }
}

List<ServiceProvider> serviceProvidersFromResponse(Map<String, Object?>? json) {
  if (!_success(json)) {
    return const <ServiceProvider>[];
  }
  final Object? raw = _map(json!['data'])?['items'];
  if (raw is! List) {
    return const <ServiceProvider>[];
  }
  return <ServiceProvider>[
    for (final Object? item in raw)
      if (_map(item) case final Map<String, Object?> provider)
        if (_providerName(provider).isNotEmpty)
          ServiceProvider(
            id: _text(provider['id']),
            name: _providerName(provider),
            type: _text(provider['type']),
            area: _providerArea(provider),
          ),
  ];
}

List<String> providersFromResponse(Map<String, Object?>? json) {
  return <String>[
    for (final ServiceProvider provider in serviceProvidersFromResponse(json))
      provider.name,
  ];
}

String _providerArea(Map<String, Object?> provider) {
  final Map<String, Object?>? area = _map(provider['area']);
  final String named = _text(area?['name']);
  if (named.isNotEmpty) {
    return named;
  }
  final String path = _text(area?['path_label']);
  if (path.isNotEmpty) {
    return path;
  }
  final String region = _text(provider['registered_region']);
  if (region.isEmpty || region.toLowerCase() == 'region') {
    return '';
  }
  return region;
}

/// `pagination.has_next` from the service provider list.
bool serviceProvidersHaveNext(Map<String, Object?>? json) {
  if (json == null) {
    return false;
  }
  final Map<String, Object?>? data = _map(json['data']);
  return _hasNext(json, data ?? const <String, Object?>{});
}

String _providerName(Map<String, Object?> provider) {
  for (final String key in const <String>[
    'name',
    'provider_name',
    'branch_name',
    'title',
  ]) {
    final String text = _text(provider[key]);
    if (text.isNotEmpty) {
      return text;
    }
  }
  return '';
}

class SubmittedTicket {
  const SubmittedTicket({required this.ticket, required this.message});

  final String ticket;
  final String message;
}

class GrievanceChoice {
  const GrievanceChoice({
    required this.id,
    required this.name,
    this.group = '',
  });

  final String id;
  final String name;

  /// Category name for a type, so the type list can follow the category.
  final String group;
}

class GrievanceOptions {
  const GrievanceOptions({
    required this.categories,
    required this.types,
    required this.minDescriptionLength,
    required this.mobileChannel,
    required this.webChannel,
  });

  final List<GrievanceChoice> categories;
  final List<GrievanceChoice> types;
  final int minDescriptionLength;
  final String mobileChannel;
  final String webChannel;

  List<GrievanceChoice> typesFor(String categoryId) {
    String name = categoryId;
    for (final GrievanceChoice category in categories) {
      if (category.id == categoryId) {
        name = category.name;
        break;
      }
    }
    return <GrievanceChoice>[
      for (final GrievanceChoice type in types)
        if (type.group == name || type.group == categoryId) type,
    ];
  }
}

/// Multipart fields accepted by `POST /api/proxy/api/v1/grievances`.
Map<String, Object?> grievanceSubmitBody({
  required String clientSubmissionUuid,
  required String submissionChannel,
  required String submitterType,
  required String submitterName,
  required String countryCode,
  required String phoneNumber,
  required String contactEmail,
  required String administrativeArea,
  required String administrativeUnit,
  required String serviceCategory,
  required String grievanceType,
  required String description,
  required String desiredOutcome,
  required bool consent,
  required bool anonymous,
  String? serviceProviderId,
}) {
  return <String, Object?>{
    'client_submission_uuid': clientSubmissionUuid,
    'submission_channel': submissionChannel,
    'submitter_type': submitterType,
    'submitter_name': submitterName,
    'country_code': countryCode,
    'phone_number': phoneNumber,
    if (contactEmail.trim().isNotEmpty) 'contact_email': contactEmail.trim(),
    'administrative_area': administrativeArea,
    if (administrativeUnit.trim().isNotEmpty)
      'administrative_unit': administrativeUnit.trim(),
    'service_category': serviceCategory,
    'grievance_type': grievanceType,
    if (serviceProviderId != null && serviceProviderId.trim().isNotEmpty)
      'associated_service_provider': serviceProviderId.trim(),
    'description': description,
    if (desiredOutcome.trim().isNotEmpty)
      'desired_outcome': desiredOutcome.trim(),
    'consent_given': consent ? 1 : 0,
    'is_anonymous': anonymous ? 1 : 0,
  };
}

GrievanceOptions? optionsFromResponse(Map<String, Object?>? json) {
  if (!_success(json)) {
    return null;
  }
  final Map<String, Object?>? data = _map(json!['data']);
  if (data == null) {
    return null;
  }
  final List<({int order, GrievanceChoice choice})> categoryRows =
      <({int order, GrievanceChoice choice})>[
        for (final Object? item in _list(data['service_categories']))
          if (_map(item) case final Map<String, Object?> category)
            if (_text(category['code']).isNotEmpty &&
                _text(category['category_name']).isNotEmpty)
              (
                order: int.tryParse(_text(category['sort_order'])) ?? 0,
                choice: GrievanceChoice(
                  id: _text(category['code']),
                  name: _text(category['category_name']),
                ),
              ),
      ];
  categoryRows.sort((
    ({int order, GrievanceChoice choice}) left,
    ({int order, GrievanceChoice choice}) right,
  ) {
    final int byOrder = left.order.compareTo(right.order);
    if (byOrder != 0) {
      return byOrder;
    }
    return left.choice.name.compareTo(right.choice.name);
  });
  final List<GrievanceChoice> categories = <GrievanceChoice>[
    for (final ({int order, GrievanceChoice choice}) row in categoryRows)
      row.choice,
  ];
  final List<GrievanceChoice> types = <GrievanceChoice>[
    for (final Object? item in _list(data['grievance_types']))
      if (_map(item) case final Map<String, Object?> type)
        if (_text(type['grievance_type_id']).isNotEmpty &&
            _text(type['type_name']).isNotEmpty)
          GrievanceChoice(
            id: _text(type['grievance_type_id']),
            name: _text(type['type_name']),
            group: _text(type['service_category']),
          ),
  ];
  if (categories.isEmpty || types.isEmpty) {
    return null;
  }
  final int min = int.tryParse(_text(data['min_description_length'])) ?? 20;
  return GrievanceOptions(
    categories: categories,
    types: types,
    minDescriptionLength: min < 1 ? 20 : min,
    mobileChannel: _channelLabel(data, 'Mobile App'),
    webChannel: _channelLabel(data, 'Web Portal'),
  );
}

String _channelLabel(Map<String, Object?> data, String fallback) {
  for (final Object? item in _list(data['submission_channels'])) {
    if (_text(item) == fallback) {
      return fallback;
    }
  }
  final String code = fallback == 'Mobile App' ? 'APP' : 'WEB';
  for (final Object? item in _list(data['submission_types'])) {
    final Map<String, Object?>? channel = _map(item);
    if (channel == null) {
      continue;
    }
    if (_text(channel['code']) == code &&
        _text(channel['type_name']).isNotEmpty) {
      return _text(channel['type_name']);
    }
  }
  return fallback;
}

List<Object?> _list(Object? value) {
  if (value is List) {
    return value;
  }
  return const <Object?>[];
}

bool _success(Map<String, Object?>? json) {
  if (json == null) {
    return false;
  }
  final Object? status = json['status'];
  if (status is String &&
      status.trim().isNotEmpty &&
      status.trim().toLowerCase() != 'success') {
    return false;
  }
  return true;
}

/// One grievance, including timeline notes, from the ticket timeline.
GrievanceRecord? grievanceFromTimeline(Map<String, Object?>? json) {
  if (!_success(json)) {
    return null;
  }
  final Map<String, Object?>? data = _map(json!['data']);
  if (data == null || _text(data['ticket_number']).isEmpty) {
    return null;
  }
  final List<GrievanceNote> notes = <GrievanceNote>[];
  for (final Object? item in _list(data['timeline'])) {
    final Map<String, Object?>? event = _map(item);
    if (event == null || event['is_internal'] == true) {
      continue;
    }
    final String body = _text(event['body']);
    if (body.isEmpty) {
      continue;
    }
    notes.add(
      GrievanceNote(text: body, date: _date(_text(event['created_on']))),
    );
  }
  return _record(data).copyWith(notes: notes);
}

/// `data.ticket_number` after a grievance is created.
SubmittedTicket? submittedFromResponse(Map<String, Object?>? json) {
  if (!_success(json)) {
    return null;
  }
  final String ticket = _text(_map(json!['data'])?['ticket_number']);
  if (ticket.isEmpty) {
    return null;
  }
  return SubmittedTicket(ticket: ticket, message: _text(json['message']));
}

class GrievancePage {
  const GrievancePage({required this.items, required this.hasNext});

  final List<GrievanceRecord> items;
  final bool hasNext;
}

/// `data.items` from the grievance list. `status` may be success.
GrievancePage? grievancesFromResponse(Map<String, Object?>? json) {
  if (json == null) {
    return null;
  }
  final Object? status = json['status'];
  if (status is String &&
      status.trim().isNotEmpty &&
      status.trim().toLowerCase() != 'success') {
    return null;
  }
  final Map<String, Object?>? data = _map(json['data']);
  if (data == null) {
    return null;
  }
  final Object? rawItems = data['items'];
  if (rawItems is! List) {
    return null;
  }
  return GrievancePage(
    items: <GrievanceRecord>[
      for (final Object? item in rawItems)
        if (_map(item) != null) _record(_map(item)!),
    ],
    hasNext: _hasNext(json, data),
  );
}

bool _hasNext(Map<String, Object?> json, Map<String, Object?> data) {
  final Map<String, Object?>? page =
      _map(data['pagination']) ?? _map(json['pagination']);
  return page?['has_next'] == true;
}

GrievanceRecord _record(Map<String, Object?> item) {
  final Map<String, Object?> hierarchy =
      _map(item['administrative_hierarchy']) ?? const <String, Object?>{};
  final String ticket = _text(item['ticket_number']);
  final String name = _text(item['name']);
  final String typeName = _text(item['grievance_type_name']);
  final String description = _text(item['description']);
  final String id = ticket.isNotEmpty ? ticket : name;
  final String filed = _text(item['submitted_on']).isNotEmpty
      ? _text(item['submitted_on'])
      : _text(_map(item['sla'])?['sla_start_at']);
  return GrievanceRecord(
    id: id,
    reference: ticket.isNotEmpty ? ticket : id,
    categoryId: _text(item['service_category']),
    typeId: typeName.isNotEmpty ? typeName : _text(item['grievance_type']),
    regionId: _text(hierarchy['region']),
    woredaId: _text(hierarchy['woreda']),
    kebele: _text(hierarchy['kebele']),
    statusId: _statusId(_text(item['status'])),
    filed: _date(filed),
    updated: _date(_text(item['updated_at'])),
    title: typeName.isNotEmpty ? typeName : description,
    description: description,
    place: _text(item['location']),
  );
}

String _statusId(String status) {
  final String value = status.trim().toLowerCase();
  if (value.contains('progress')) {
    return 'inProgress';
  }
  if (value.contains('assign')) {
    return 'assigned';
  }
  if (value.contains('submit')) {
    return 'submitted';
  }
  if (value.contains('more')) {
    return 'moreInfo';
  }
  if (value.contains('resolv')) {
    return 'resolved';
  }
  if (value.contains('close')) {
    return 'closed';
  }
  if (value.contains('await')) {
    return 'awaitingYou';
  }
  return 'inProgress';
}

String _date(String raw) {
  final String trimmed = raw.trim();
  if (trimmed.isEmpty) {
    return '';
  }
  final DateTime? parsed = DateTime.tryParse(trimmed.replaceFirst(' ', 'T'));
  if (parsed == null) {
    return trimmed;
  }
  const List<String> months = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${parsed.day} ${months[parsed.month - 1]} ${parsed.year}';
}

Map<String, Object?>? _map(Object? value) {
  if (value is! Map) {
    return null;
  }
  return <String, Object?>{
    for (final MapEntry<Object?, Object?> entry in value.entries)
      entry.key.toString(): entry.value,
  };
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
