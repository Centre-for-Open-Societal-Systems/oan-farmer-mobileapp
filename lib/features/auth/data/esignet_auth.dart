import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_result.dart';
import 'fayda_id.dart';
import 'local_account.dart';

/// Starts National ID sign-in by asking the farmer service for the eSignet page.
///
/// The UIN and PIN are entered on that hosted page. This client only opens
/// the returned address and, after eSignet redirects back, exchanges the code.
class EsignetAuth {
  EsignetAuth(this.client, {this.iamBaseUrl = ApiEndpoints.iamBaseUrl});

  final ApiClient client;
  final String iamBaseUrl;

  Future<EsignetStart> start() async {
    final ApiResult providers = await client.send(
      method: 'GET',
      path: ApiEndpoints.iamProviders,
      baseUrl: iamBaseUrl,
      authenticated: false,
    );
    if (!providers.ok || providers.json == null) {
      return EsignetStart.failed(
        _message(providers, 'National ID is unavailable.'),
      );
    }
    final String? key = _providerKey(providers.json!);
    if (key == null) {
      return const EsignetStart.failed('National ID is unavailable.');
    }

    final ApiResult started = await client.send(
      method: 'POST',
      path: ApiEndpoints.iamLogin,
      baseUrl: iamBaseUrl,
      authenticated: false,
      body: <String, String>{'key': key, 'return_url': iamBaseUrl},
    );
    if (!started.ok || started.json == null) {
      return EsignetStart.failed(
        _message(started, 'National ID sign-in could not start.'),
      );
    }
    final Map<String, dynamic>? loginData = _object(_data(started.json!));
    final String redirect = loginData?['redirect_url'] as String? ?? '';
    final Uri? authorize = Uri.tryParse(redirect);
    if (authorize == null || !authorize.hasScheme || authorize.host.isEmpty) {
      return const EsignetStart.failed('National ID sign-in could not start.');
    }
    final String redirectUri = authorize.queryParameters['redirect_uri'] ?? '';
    return EsignetStart.ready(
      EsignetLaunch(
        authorizeUrl: authorize,
        providerKey: key,
        callback: Uri.tryParse(redirectUri),
      ),
    );
  }

  Future<EsignetSignIn> complete({
    required String code,
    required String state,
    required String providerKey,
  }) async {
    if (code.isEmpty || state.isEmpty || providerKey.isEmpty) {
      return const EsignetSignIn.failed(
        'National ID sign-in was not accepted.',
      );
    }
    final ApiResult token = await client.send(
      method: 'POST',
      path: ApiEndpoints.iamToken,
      baseUrl: iamBaseUrl,
      authenticated: false,
      body: <String, String>{'code': code, 'state': state, 'key': providerKey},
    );
    final String? accessToken = _accessToken(token);
    if (!token.ok || accessToken == null || accessToken.isEmpty) {
      return EsignetSignIn.failed(
        _message(token, 'National ID sign-in was not accepted.'),
      );
    }

    final ApiResult me = await client.send(
      method: 'GET',
      path: ApiEndpoints.authMe,
      baseUrl: iamBaseUrl,
      authenticated: false,
      headers: <String, String>{'authorization': 'Bearer ${token.token}'},
    );
    final Map<String, dynamic> profile = me.ok && me.json != null
        ? _object(_data(me.json!)) ?? me.json!
        : <String, dynamic>{};

    return EsignetSignIn.ok(
      _account(
        accessToken: accessToken,
        refreshToken: _refreshToken(token),
        profile: profile,
        raw: me.body.isEmpty ? token.body : me.body,
        faydaId: _faydaId(token, me, profile, accessToken),
      ),
    );
  }
}

class EsignetLaunch {
  const EsignetLaunch({
    required this.authorizeUrl,
    required this.providerKey,
    required this.callback,
  });

  /// Hosted eSignet address from `redirect_url`.
  final Uri authorizeUrl;
  final String providerKey;

  /// Where eSignet sends the farmer after login. Null when the address omits it.
  final Uri? callback;
}

class EsignetStart {
  const EsignetStart.ready(this.launch) : message = null;

  const EsignetStart.failed(this.message) : launch = null;

  final EsignetLaunch? launch;
  final String? message;

  bool get ok => launch != null;
}

class EsignetSignIn {
  const EsignetSignIn.ok(this.account) : message = null;

  const EsignetSignIn.failed(this.message) : account = null;

  final LocalAccount? account;
  final String? message;

  bool get ok => account != null;
}

/// Code and state from the eSignet redirect, or an error from that redirect.
class EsignetRedirect {
  const EsignetRedirect._({this.code, this.state, this.error});

  final String? code;
  final String? state;
  final String? error;

  bool get accepted => code != null && state != null && error == null;
}

/// Reads the redirect that ends the hosted eSignet page.
///
/// Returns null while the farmer is still on the eSignet site.
EsignetRedirect? esignetRedirect({
  required Uri navigation,
  required Uri authorize,
  Uri? callback,
}) {
  if (_samePlace(navigation, authorize)) {
    return null;
  }
  final bool callbackHit = callback != null && _samePlace(navigation, callback);
  final bool leftEsignet = navigation.host != authorize.host;
  if (!callbackHit && !leftEsignet) {
    return null;
  }
  final Map<String, String> params = _params(navigation);
  final String? error = _first(params, const <String>[
    'error_description',
    'error',
  ]);
  if (error != null) {
    return EsignetRedirect._(error: error);
  }
  final String? code = params['code'];
  final String? state = params['state'];
  if (code == null || code.isEmpty || state == null || state.isEmpty) {
    return callbackHit
        ? const EsignetRedirect._(
            error: 'National ID sign-in was not accepted.',
          )
        : null;
  }
  return EsignetRedirect._(code: code, state: state);
}

Map<String, String> _params(Uri uri) {
  if (uri.queryParameters.isNotEmpty) {
    return uri.queryParameters;
  }
  if (uri.fragment.isEmpty) {
    return const <String, String>{};
  }
  return Uri.splitQueryString(uri.fragment);
}

String? _first(Map<String, String> params, List<String> keys) {
  for (final String key in keys) {
    final String? value = params[key];
    if (value != null && value.trim().isNotEmpty) {
      return value.trim();
    }
  }
  return null;
}

bool _samePlace(Uri left, Uri right) {
  return left.host == right.host && _path(left.path) == _path(right.path);
}

String _path(String path) {
  if (path.length > 1 && path.endsWith('/')) {
    return path.substring(0, path.length - 1);
  }
  return path;
}

String? _providerKey(Map<String, dynamic> json) {
  final Map<String, dynamic>? data = _object(_data(json));
  if (data == null) {
    return null;
  }
  final String preferred = data['default_provider'] as String? ?? '';
  final Object? providers = data['providers'];
  if (providers is! List) {
    return preferred.isEmpty ? null : preferred;
  }
  final List<String> keys = <String>[];
  for (final Object? item in providers) {
    final Map<String, dynamic>? provider = _object(item);
    final String key = provider?['key'] as String? ?? '';
    if (key.isNotEmpty) {
      keys.add(key);
    }
  }
  if (keys.contains(preferred)) {
    return preferred;
  }
  if (keys.isNotEmpty) {
    return keys.first;
  }
  return preferred.isEmpty ? null : preferred;
}

LocalAccount _account({
  required String accessToken,
  required String? refreshToken,
  required Map<String, dynamic> profile,
  required String raw,
  required String faydaId,
}) {
  final String user = profile['user'] as String? ?? '';
  final String loginEmail = profile['login_email'] as String? ?? '';
  final String email = loginEmail.contains('@')
      ? loginEmail
      : user.contains('@')
      ? user
      : 'farmer@iam.internal';
  final String first = (profile['first_name'] as String? ?? '').trim();
  final String last = (profile['last_name'] as String? ?? '').trim();
  final String name = '$first $last'.trim();
  final String phone = profile['phone_number'] as String? ?? '';
  return LocalAccount(
    email: email,
    fullName: name.isEmpty ? 'IAM User' : name,
    phone: phone,
    passwordHash: hashFarmerPassword(
      email,
      'esignet-${DateTime.now().microsecondsSinceEpoch}',
    ),
    role: _role(profile['roles']),
    token: accessToken,
    authToken: accessToken,
    refreshToken: refreshToken ?? '',
    pending: false,
    serverBody: raw,
    faydaId: faydaId,
  );
}

String _faydaId(
  ApiResult token,
  ApiResult me,
  Map<String, dynamic> profile,
  String accessToken,
) {
  for (final String candidate in <String>[
    faydaIdFrom(profile),
    faydaIdFrom(me.json),
    faydaIdFrom(token.json),
    faydaIdFromRaw(accessToken),
    faydaIdFromRaw(token.token ?? ''),
    faydaIdFromRaw(token.authToken ?? ''),
  ]) {
    if (candidate.isNotEmpty) {
      return candidate;
    }
  }
  return '';
}

/// Bearer from the eSignet token response. `access_token` wins, then `auth_token`.
String? _accessToken(ApiResult token) {
  final String? bearer = token.token;
  if (bearer != null && bearer.isNotEmpty) {
    return bearer;
  }
  final String? cookie = token.authToken;
  if (cookie != null && cookie.isNotEmpty) {
    return cookie;
  }
  return null;
}

String? _refreshToken(ApiResult token) {
  final Map<String, dynamic>? data = token.json == null
      ? null
      : _object(_data(token.json!));
  final Object? value = data?['refresh_token'];
  if (value is String && value.isNotEmpty) {
    return value;
  }
  final String? cookie = token.refreshToken;
  if (cookie != null && cookie.isNotEmpty) {
    return cookie;
  }
  return null;
}

String _role(Object? roles) {
  if (roles is List) {
    for (final Object? role in roles) {
      if (role is String && role.trim().isNotEmpty) {
        return role.trim();
      }
    }
  }
  return 'OAN Farmer';
}

Map<String, dynamic>? _data(Map<String, dynamic> json) {
  final Object? data = json['data'];
  if (data is Map<String, dynamic>) {
    return data;
  }
  if (data is Map) {
    return data.map(
      (dynamic key, dynamic value) => MapEntry(key.toString(), value),
    );
  }
  return json;
}

Map<String, dynamic>? _object(Object? value) {
  if (value is Map<String, dynamic>) {
    return value;
  }
  if (value is Map) {
    return value.map(
      (dynamic key, dynamic value) => MapEntry(key.toString(), value),
    );
  }
  return null;
}

String _message(ApiResult result, String fallback) {
  final String? message = result.message?.trim();
  if (message != null && message.isNotEmpty) {
    return message;
  }
  return fallback;
}
