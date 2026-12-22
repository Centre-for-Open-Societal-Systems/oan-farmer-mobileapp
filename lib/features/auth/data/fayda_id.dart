import 'dart:convert';

/// Fayda / National ID found on an eSignet login, token, or profile payload.
String faydaIdFrom(Object? value) {
  return _walk(value, 0);
}

/// Fayda ID stored in a JSON body or a JWT.
String faydaIdFromRaw(String raw) {
  final String trimmed = raw.trim();
  if (trimmed.isEmpty) {
    return '';
  }
  final String jwt = _jwtFayda(trimmed);
  if (jwt.isNotEmpty) {
    return jwt;
  }
  try {
    return faydaIdFrom(jsonDecode(trimmed));
  } on Object {
    return _looksLikeFayda(trimmed) ? trimmed : '';
  }
}

const List<String> _keys = <String>[
  'fayda_id',
  'faydaid',
  'fayda',
  'farmer_fayda_id',
  'national_id',
  'nationalid',
  'national_id_number',
  'uin',
  'individual_id',
  'individualid',
  'id_number',
  'fan',
  'fin',
];

String _walk(Object? value, int depth) {
  if (value == null || depth > 6) {
    return '';
  }
  if (value is String) {
    final String jwt = _jwtFayda(value);
    if (jwt.isNotEmpty) {
      return jwt;
    }
    final String trimmed = value.trim();
    if (trimmed.startsWith('{') || trimmed.startsWith('[')) {
      try {
        return _walk(jsonDecode(trimmed), depth + 1);
      } on Object {
        return '';
      }
    }
    return '';
  }
  if (value is List) {
    for (final Object? item in value) {
      final String found = _walk(item, depth + 1);
      if (found.isNotEmpty) {
        return found;
      }
    }
    return '';
  }
  if (value is! Map) {
    return '';
  }
  final Map<String, Object?> json = <String, Object?>{
    for (final MapEntry<Object?, Object?> entry in value.entries)
      entry.key.toString(): entry.value,
  };
  for (final String key in _keys) {
    final String found = _idText(_valueFor(json, key));
    if (found.isNotEmpty) {
      return found;
    }
  }
  final String user = _idText(_valueFor(json, 'user'));
  if (_looksLikeFayda(user)) {
    return user;
  }
  for (final Object? nested in json.values) {
    final String found = _walk(nested, depth + 1);
    if (found.isNotEmpty) {
      return found;
    }
  }
  return '';
}

Object? _valueFor(Map<String, Object?> json, String key) {
  if (json.containsKey(key)) {
    return json[key];
  }
  final String compact = key.replaceAll('_', '');
  for (final MapEntry<String, Object?> entry in json.entries) {
    if (entry.key.toLowerCase().replaceAll('_', '') == compact) {
      return entry.value;
    }
  }
  return null;
}

String _idText(Object? value) {
  if (value is num) {
    return value.toString();
  }
  if (value is! String) {
    return '';
  }
  return value.trim();
}

bool _looksLikeFayda(String value) {
  if (value.length < 10 || value.length > 20) {
    return false;
  }
  return RegExp(r'^\d+$').hasMatch(value);
}

String _jwtFayda(String token) {
  final List<String> parts = token.split('.');
  if (parts.length != 3) {
    return '';
  }
  try {
    final String payload = utf8.decode(
      base64Url.decode(base64Url.normalize(parts[1])),
    );
    return _walk(jsonDecode(payload), 1);
  } on Object {
    return '';
  }
}
