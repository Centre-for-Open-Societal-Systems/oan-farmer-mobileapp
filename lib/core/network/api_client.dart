import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../constants/api_endpoints.dart';
import '../constants/app_config.dart';
import 'api_result.dart';

/// Saved farmer credentials attached to later gateway calls.
abstract class ApiCredentials {
  Future<String?> bearerToken();
  Future<String?> sessionCookie();

  /// Website session (`auth_token`) for the consent host. Gateway calls omit it.
  Future<String?> portalCookie() async => null;
}

/// Shared JSON client for the OpenAgriNet gateway.
///
/// Feature services call [get], [post], [put], [patch], and [delete].
/// Status codes and dropped connections come back as [ApiResult].
class ApiClient {
  ApiClient({
    required this.client,
    required this.baseUrl,
    this.credentials,
    this.timeout = AppConfig.syncTimeout,
  });

  final http.Client client;
  final String baseUrl;
  final ApiCredentials? credentials;
  final Duration timeout;

  Future<ApiResult> get(
    String path, {
    Map<String, String>? query,
    bool authenticated = true,
    String? baseUrl,
    Map<String, String>? headers,
  }) {
    return send(
      method: 'GET',
      path: path,
      query: query,
      authenticated: authenticated,
      baseUrl: baseUrl,
      headers: headers,
    );
  }

  Future<ApiResult> post(
    String path, {
    Object? body,
    Map<String, String>? query,
    bool authenticated = true,
  }) {
    return send(
      method: 'POST',
      path: path,
      body: body,
      query: query,
      authenticated: authenticated,
    );
  }

  Future<ApiResult> put(
    String path, {
    Object? body,
    Map<String, String>? query,
    bool authenticated = true,
  }) {
    return send(
      method: 'PUT',
      path: path,
      body: body,
      query: query,
      authenticated: authenticated,
    );
  }

  Future<ApiResult> patch(
    String path, {
    Object? body,
    Map<String, String>? query,
    bool authenticated = true,
  }) {
    return send(
      method: 'PATCH',
      path: path,
      body: body,
      query: query,
      authenticated: authenticated,
    );
  }

  Future<ApiResult> delete(
    String path, {
    Object? body,
    Map<String, String>? query,
    bool authenticated = true,
  }) {
    return send(
      method: 'DELETE',
      path: path,
      body: body,
      query: query,
      authenticated: authenticated,
    );
  }

  Future<ApiResult> send({
    required String method,
    required String path,
    Object? body,
    Map<String, String>? query,
    bool authenticated = true,
    String? baseUrl,
    Map<String, String>? headers,
  }) async {
    final Uri? uri = _uri(path, query, baseUrl);
    if (uri == null) {
      return const ApiResult.offline(
        message: 'The service address is missing.',
      );
    }
    final http.Request request = http.Request(method, uri);
    request.headers.addAll(await _headers(authenticated, baseUrl: baseUrl));
    if (headers != null) {
      request.headers.addAll(headers);
    }
    if (body != null) {
      request.body = jsonEncode(body);
    }
    try {
      final http.StreamedResponse streamed = await client
          .send(request)
          .timeout(timeout);
      final String responseBody = await streamed.stream.bytesToString();
      return interpretResponse(
        statusCode: streamed.statusCode,
        body: responseBody,
        headers: streamed.headers,
      );
    } on TimeoutException {
      return const ApiResult.offline();
    } on http.ClientException {
      return const ApiResult.offline();
    } on Object {
      return const ApiResult.offline();
    }
  }

  Uri? _uri(String path, Map<String, String>? query, [String? baseUrl]) {
    final String host = baseUrl ?? this.baseUrl;
    final String root = host.endsWith('/')
        ? host.substring(0, host.length - 1)
        : host;
    final String suffix = path.startsWith('/') ? path : '/$path';
    final Uri? uri = Uri.tryParse('$root$suffix');
    if (uri == null || !uri.hasScheme) {
      return null;
    }
    if (query == null || query.isEmpty) {
      return uri;
    }
    return uri.replace(queryParameters: query);
  }

  Future<Map<String, String>> _headers(
    bool authenticated, {
    String? baseUrl,
  }) async {
    final Map<String, String> headers = <String, String>{
      'accept': 'application/json',
      'content-type': 'application/json; charset=utf-8',
    };
    if (!authenticated || credentials == null) {
      return headers;
    }
    final String host = baseUrl ?? this.baseUrl;
    final bool portal = _usesAuthToken(host);
    final String? portalCookie = await credentials!.portalCookie();
    final String? sessionCookie = await credentials!.sessionCookie();
    final String? token = await credentials!.bearerToken();
    String? cookie = portal && portalCookie != null && portalCookie.isNotEmpty
        ? portalCookie
        : sessionCookie;
    if (portal &&
        token != null &&
        token.isNotEmpty &&
        (cookie == null || !cookie.contains('auth_token='))) {
      final String auth = 'auth_token=$token';
      cookie = cookie == null || cookie.isEmpty ? auth : '$cookie; $auth';
    }
    if (cookie != null && cookie.isNotEmpty) {
      headers['cookie'] = cookie;
    }
    if (token != null && token.isNotEmpty) {
      headers['authorization'] = 'Bearer $token';
    }
    return headers;
  }

  /// Consent, grievance, and the farmer service read the eSignet `auth_token`.
  bool _usesAuthToken(String host) {
    return host == ApiEndpoints.consentBaseUrl ||
        host == ApiEndpoints.grievanceBaseUrl ||
        host == ApiEndpoints.grievanceServiceBaseUrl ||
        host == ApiEndpoints.iamBaseUrl ||
        host == ApiEndpoints.marketplaceBaseUrl ||
        host == ApiEndpoints.consentServiceBaseUrl;
  }
}
