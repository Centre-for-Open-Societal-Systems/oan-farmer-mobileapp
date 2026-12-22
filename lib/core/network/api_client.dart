import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../constants/api_endpoints.dart';
import '../constants/app_config.dart';
import 'api_log.dart';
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
    this.onUnauthorized,
  });

  final http.Client client;
  final String baseUrl;
  final ApiCredentials? credentials;
  final Duration timeout;

  /// Called when a signed-in request returns 401.
  final void Function()? onUnauthorized;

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

  /// Multipart body. [fileField] is repeated once per file. [fields] are text
  /// parts. The JSON content type is left off so the boundary can be set.
  Future<ApiResult> postForm(
    String path, {
    Map<String, String> fields = const <String, String>{},
    String fileField = 'file',
    List<({String name, List<int> bytes})> files =
        const <({String name, List<int> bytes})>[],
    bool authenticated = true,
    String? baseUrl,
  }) async {
    final Uri? uri = _uri(path, null, baseUrl);
    if (uri == null) {
      logApiFailure(
        method: 'POST',
        uri: null,
        reason: 'missing address for $path',
      );
      return const ApiResult.offline(
        message: 'The service address is missing.',
      );
    }
    final http.MultipartRequest request = http.MultipartRequest('POST', uri);
    final Map<String, String> headers = await _headers(
      authenticated,
      baseUrl: baseUrl,
    );
    headers.remove('content-type');
    request.headers.addAll(headers);
    request.fields.addAll(fields);
    for (final ({String name, List<int> bytes}) file in files) {
      request.files.add(
        http.MultipartFile.fromBytes(
          fileField,
          file.bytes,
          filename: file.name,
          contentType: _fileType(file.name),
        ),
      );
    }
    logApiRequest(
      method: 'POST',
      uri: uri,
      body: <String, Object?>{
        ...fields,
        if (files.isNotEmpty)
          fileField: <String>[for (final file in files) file.name],
      },
    );
    try {
      final http.StreamedResponse streamed = await client
          .send(request)
          .timeout(timeout);
      final String responseBody = await streamed.stream.bytesToString();
      final ApiResult result = interpretResponse(
        statusCode: streamed.statusCode,
        body: responseBody,
        headers: streamed.headers,
      );
      logApiResponse(
        method: 'POST',
        uri: uri,
        statusCode: result.statusCode,
        status: result.status.name,
        message: result.message,
        body: result.body,
      );
      _noteUnauthorized(authenticated, result);
      return result;
    } on TimeoutException {
      logApiFailure(method: 'POST', uri: uri, reason: 'timed out');
      return const ApiResult.offline();
    } on http.ClientException catch (error) {
      logApiFailure(method: 'POST', uri: uri, reason: error.message);
      return const ApiResult.offline();
    } on Object catch (error) {
      logApiFailure(method: 'POST', uri: uri, reason: '$error');
      return const ApiResult.offline();
    }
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
      logApiFailure(
        method: method,
        uri: null,
        reason: 'missing address for $path',
      );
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
    logApiRequest(method: method, uri: uri, body: body);
    try {
      final http.StreamedResponse streamed = await client
          .send(request)
          .timeout(timeout);
      final String responseBody = await streamed.stream.bytesToString();
      final ApiResult result = interpretResponse(
        statusCode: streamed.statusCode,
        body: responseBody,
        headers: streamed.headers,
      );
      logApiResponse(
        method: method,
        uri: uri,
        statusCode: result.statusCode,
        status: result.status.name,
        message: result.message,
        body: result.body,
      );
      _noteUnauthorized(authenticated, result);
      return result;
    } on TimeoutException {
      logApiFailure(method: method, uri: uri, reason: 'timed out');
      return const ApiResult.offline();
    } on http.ClientException catch (error) {
      logApiFailure(method: method, uri: uri, reason: error.message);
      return const ApiResult.offline();
    } on Object catch (error) {
      logApiFailure(method: method, uri: uri, reason: '$error');
      return const ApiResult.offline();
    }
  }

  void _noteUnauthorized(bool authenticated, ApiResult result) {
    if (!authenticated || result.status != ApiStatus.unauthorized) {
      return;
    }
    onUnauthorized?.call();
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
    return host == ApiEndpoints.catalogBaseUrl ||
        host == ApiEndpoints.consentBaseUrl ||
        host == ApiEndpoints.grievanceBaseUrl ||
        host == ApiEndpoints.grievanceServiceBaseUrl ||
        host == ApiEndpoints.iamBaseUrl ||
        host == ApiEndpoints.marketplaceBaseUrl ||
        host == ApiEndpoints.consentServiceBaseUrl;
  }
}

/// MIME type for a grievance attachment. Unknown names stay unset.
MediaType? _fileType(String name) {
  final int dot = name.lastIndexOf('.');
  final String ext = dot < 0 ? '' : name.substring(dot + 1).toLowerCase();
  return switch (ext) {
    'png' => MediaType('image', 'png'),
    'jpg' || 'jpeg' => MediaType('image', 'jpeg'),
    'gif' => MediaType('image', 'gif'),
    'webp' => MediaType('image', 'webp'),
    'pdf' => MediaType('application', 'pdf'),
    'mp3' => MediaType('audio', 'mpeg'),
    'm4a' || 'mp4' => MediaType('audio', 'mp4'),
    'wav' => MediaType('audio', 'wav'),
    _ => null,
  };
}
