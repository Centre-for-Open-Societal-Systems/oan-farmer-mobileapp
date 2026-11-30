import 'package:flutter/foundation.dart';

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

  Future<ApiResult> providers() {
    return _call(
      'GET',
      ApiEndpoints.serviceProviders,
      query: const <String, String>{'page_size': '20'},
      baseUrl: ApiEndpoints.grievanceBaseUrl,
    );
  }

  Future<ApiResult> options() {
    return _call(
      'GET',
      ApiEndpoints.grievanceOptions,
      baseUrl: ApiEndpoints.grievanceServiceBaseUrl,
    );
  }

  Future<ApiResult> submit(Map<String, Object?> body) {
    return _call(
      'POST',
      ApiEndpoints.grievanceTickets,
      body: body,
      baseUrl: ApiEndpoints.grievanceServiceBaseUrl,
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

  /// Prints the call and its status. Every grievance request goes through here.
  Future<ApiResult> _call(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
    String? baseUrl,
  }) async {
    final String queryText = query == null || query.isEmpty
        ? ''
        : ' query=$query';
    final String bodyText = body == null ? '' : ' body=$body';
    debugPrint('Grievance API $method $path$queryText$bodyText');
    final ApiResult result = await client.send(
      method: method,
      path: path,
      query: query,
      body: body,
      baseUrl: baseUrl,
    );
    final String detail = result.message == null ? '' : ' ${result.message}';
    debugPrint(
      'Grievance API $method $path -> ${result.statusCode} ${result.status.name}$detail',
    );
    return result;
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

List<String> providersFromResponse(Map<String, Object?>? json) {
  if (json == null) {
    return const <String>[];
  }
  final Object? status = json['status'];
  if (status is String &&
      status.trim().isNotEmpty &&
      status.trim().toLowerCase() != 'success') {
    return const <String>[];
  }
  final Object? raw = _map(json['data'])?['items'];
  if (raw is! List) {
    return const <String>[];
  }
  return <String>[
    for (final Object? item in raw)
      if (_map(item) case final Map<String, Object?> provider)
        if (_providerName(provider).isNotEmpty) _providerName(provider),
  ];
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

/// Body accepted by `POST /grievance/v1/grievances`.
Map<String, Object?> grievanceSubmitBody({
  required String description,
  required bool consent,
  required String submissionChannel,
  required String administrativeArea,
  String? grievanceTypeId,
}) {
  return <String, Object?>{
    'description': description,
    'consent_given': consent ? 1 : 0,
    'submission_channel': submissionChannel,
    'administrative_area': administrativeArea,
    if (grievanceTypeId != null && grievanceTypeId.trim().isNotEmpty)
      'grievance_type_id': grievanceTypeId.trim(),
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
  final List<GrievanceChoice> categories = <GrievanceChoice>[
    for (final Object? item in _list(data['service_categories']))
      if (_map(item) case final Map<String, Object?> category)
        if (_text(category['code']).isNotEmpty &&
            _text(category['category_name']).isNotEmpty)
          GrievanceChoice(
            id: _text(category['code']),
            name: _text(category['category_name']),
          ),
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
    mobileChannel: _channelName(data, 'APP', 'Mobile App'),
    webChannel: _channelName(data, 'WEB', 'Web Portal'),
  );
}

String _channelName(Map<String, Object?> data, String code, String fallback) {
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
