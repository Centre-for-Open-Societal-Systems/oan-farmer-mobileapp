import 'dart:convert';

import 'package:flutter/foundation.dart';

/// Prints one API call and its result. Secrets in the URL, body, and
/// response are replaced before they reach the console.
void logApiRequest({
  required String method,
  required Uri uri,
  Object? body,
}) {
  final String payload = body == null ? '' : ' body=${describeApiBody(body)}';
  debugPrint('API $method ${_safeUri(uri)}$payload');
}

void logApiResponse({
  required String method,
  required Uri uri,
  required int statusCode,
  String? status,
  String? message,
  String? body,
}) {
  final String name = status == null || status.isEmpty ? '' : ' $status';
  final String detail = message == null || message.isEmpty ? '' : ' $message';
  final String response = body == null || body.isEmpty
      ? ''
      : '\n${describeApiBody(body)}';
  debugPrint(
    'API $method ${_safeUri(uri)} -> $statusCode$name$detail$response',
  );
}

void logApiFailure({
  required String method,
  required Uri? uri,
  required String reason,
}) {
  final String target = uri == null ? '' : ' ${_safeUri(uri)}';
  debugPrint('API $method$target -> $reason');
}

/// JSON with sensitive fields hidden, shortened so a large payload stays readable.
String describeApiBody(Object? body) {
  Object? value = body;
  if (body is String && body.isNotEmpty) {
    try {
      value = jsonDecode(body);
    } on Object {
      return _clip(body);
    }
  }
  try {
    return _clip(jsonEncode(_redact(value)));
  } on Object {
    return _clip('$body');
  }
}

Uri _safeUri(Uri uri) {
  if (uri.queryParameters.isEmpty) {
    return uri;
  }
  return uri.replace(
    queryParameters: <String, String>{
      for (final MapEntry<String, String> entry in uri.queryParameters.entries)
        entry.key: _sensitive(entry.key) ? '***' : entry.value,
    },
  );
}

Object? _redact(Object? value) {
  if (value is Map) {
    return <String, Object?>{
      for (final MapEntry<Object?, Object?> entry in value.entries)
        entry.key.toString(): _sensitive(entry.key.toString())
            ? '***'
            : _redact(entry.value),
    };
  }
  if (value is List) {
    return <Object?>[for (final Object? item in value) _redact(item)];
  }
  return value;
}

bool _sensitive(String key) {
  final String name = key.toLowerCase().replaceAll('-', '_');
  return name.contains('password') ||
      name == 'pwd' ||
      name.contains('token') ||
      name.contains('secret') ||
      name == 'cookie' ||
      name == 'authorization' ||
      name == 'key';
}

String _clip(String value) {
  const int limit = 1500;
  if (value.length <= limit) {
    return value;
  }
  return '${value.substring(0, limit)}…';
}
