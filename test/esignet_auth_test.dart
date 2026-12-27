import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:open_agri_net/app/providers.dart';
import 'package:open_agri_net/core/database/app_database.dart';
import 'package:open_agri_net/core/l10n/app_localizations.dart';
import 'package:open_agri_net/core/network/api_client.dart';
import 'package:open_agri_net/core/sync/connectivity_port.dart';
import 'package:open_agri_net/features/auth/application/auth_providers.dart';
import 'package:open_agri_net/features/auth/application/auth_repository.dart';
import 'package:open_agri_net/features/auth/data/auth_api.dart';
import 'package:open_agri_net/features/auth/data/esignet_auth.dart';
import 'package:open_agri_net/features/auth/data/local_account.dart';
import 'package:open_agri_net/features/auth/presentation/esignet_sign_in_page.dart';

void main() {
  test('national id sign-in opens the hosted eSignet address', () async {
    final _EsignetScript script = _EsignetScript();
    final EsignetAuth auth = EsignetAuth(
      ApiClient(client: script, baseUrl: 'https://farmer.test'),
      iamBaseUrl: 'https://farmer.test',
    );

    final EsignetStart start = await auth.start();

    expect(start.ok, isTrue);
    expect(script.paths, <String>[
      '/v1/auth/iam/providers',
      '/v1/auth/iam/login',
    ]);
    expect(script.bodies[1], <String, Object?>{
      'key': 'beneficiary',
      'return_url': 'https://farmer.test',
    });
    expect(
      start.launch!.authorizeUrl.toString(),
      startsWith('https://esignet.test/authorize?'),
    );
    expect(start.launch!.providerKey, 'beneficiary');
    expect(
      start.launch!.callback.toString(),
      'https://bene-iam.test/auth/callback',
    );
    expect(script.paths, isNot(contains('/authorization/v2/authenticate')));
  });

  test('the eSignet redirect is read only after the hosted page finishes', () {
    final Uri authorize = Uri.parse(
      'https://esignet.test/authorize?response_type=code&client_id=oan-iam-bene',
    );
    final Uri callback = Uri.parse('https://bene-iam.test/auth/callback');

    expect(
      esignetRedirect(
        navigation: authorize,
        authorize: authorize,
        callback: callback,
      ),
      isNull,
    );

    final EsignetRedirect? done = esignetRedirect(
      navigation: Uri.parse(
        'https://bene-iam.test/auth/callback?code=auth-code-1&state=state-1',
      ),
      authorize: authorize,
      callback: callback,
    );
    expect(done?.accepted, isTrue);
    expect(done?.code, 'auth-code-1');
    expect(done?.state, 'state-1');

    final EsignetRedirect? rejected = esignetRedirect(
      navigation: Uri.parse(
        'https://bene-iam.test/auth/callback?error=access_denied',
      ),
      authorize: authorize,
      callback: callback,
    );
    expect(rejected?.accepted, isFalse);
    expect(rejected?.error, 'access_denied');
  });

  test('the redirect code is exchanged for the farmer session', () async {
    final _EsignetScript script = _EsignetScript();
    final EsignetAuth auth = EsignetAuth(
      ApiClient(client: script, baseUrl: 'https://farmer.test'),
      iamBaseUrl: 'https://farmer.test',
    );

    final EsignetSignIn result = await auth.complete(
      code: 'auth-code-1',
      state: 'state-1',
      providerKey: 'beneficiary',
    );

    expect(result.ok, isTrue);
    expect(script.paths, <String>['/v1/auth/iam/token', '/v1/auth/me']);
    expect(script.bodies.first, <String, Object?>{
      'code': 'auth-code-1',
      'state': 'state-1',
      'key': 'beneficiary',
    });
    expect(script.headerAt(1, 'authorization'), 'Bearer access-1');
    expect(result.account!.token, 'access-1');
    expect(result.account!.authToken, 'access-1');
    expect(result.account!.email, 'farmer@iam.internal');
    expect(result.account!.fullName, 'IAM User');
    expect(result.account!.faydaId, '0000202611240001');
    expect(result.account!.encode(), isNot(contains('auth-code-1')));
  });

  test('national id sign-in stays offline without calling eSignet', () async {
    final AppDatabase database = AppDatabase.memory();
    addTearDown(database.close);
    final _EsignetScript script = _EsignetScript();
    final AuthRepository repository = AuthRepository(
      api: AuthApi(ApiClient(client: script, baseUrl: 'https://farmer.test')),
      accounts: AccountStore(database),
      connectivity: _Offline(),
    );

    final EsignetStart start = await repository.startNationalId();

    expect(start.ok, isFalse);
    expect(script.paths, isEmpty);
  });

  testWidgets('signed-out farmers land on eSignet instead of a UIN form', (
    WidgetTester tester,
  ) async {
    final AppDatabase database = AppDatabase.memory();
    addTearDown(database.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          authGatewayProvider.overrideWithValue(_StoppedAuth()),
        ],
        child: const MaterialApp(
          localizationsDelegates: <LocalizationsDelegate<dynamic>>[
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: EsignetSignInPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('UIN/VID'), findsNothing);
    expect(find.text('Enter PIN'), findsNothing);
    expect(find.text('National ID sign-in could not start.'), findsOneWidget);
  });
}

class _StoppedAuth implements AuthGateway {
  @override
  Future<AuthAttempt> login({
    required String email,
    required String password,
  }) async {
    return const AuthAttempt.stay(AuthBlock.unavailable);
  }

  @override
  Future<AuthAttempt> register({
    required String email,
    required String password,
    required String fullName,
    required String phone,
  }) async {
    return const AuthAttempt.stay(AuthBlock.unavailable);
  }

  @override
  Future<EsignetStart> startNationalId() async {
    return const EsignetStart.failed('National ID sign-in could not start.');
  }

  @override
  Future<AuthAttempt> finishNationalId({
    required String code,
    required String state,
    required String providerKey,
  }) async {
    return const AuthAttempt.stay(AuthBlock.unavailable);
  }
}

class _Offline implements ConnectivityPort {
  @override
  Future<bool> get isOnline async => false;

  @override
  Stream<bool> get onStatusChanged => const Stream<bool>.empty();
}

class _EsignetScript extends http.BaseClient {
  final List<String> paths = <String>[];
  final List<Map<String, Object?>?> bodies = <Map<String, Object?>?>[];
  final List<Map<String, String>> sentHeaders = <Map<String, String>>[];

  String? headerAt(int index, String name) => sentHeaders[index][name];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final http.Request sent = request as http.Request;
    paths.add(sent.url.path);
    sentHeaders.add(sent.headers);
    bodies.add(
      sent.body.isEmpty ? null : jsonDecode(sent.body) as Map<String, Object?>,
    );
    final String path = sent.url.path;
    if (path.endsWith('/providers')) {
      return _json(<String, Object?>{
        'data': <String, Object?>{
          'default_provider': 'beneficiary',
          'providers': <Object?>[
            <String, String>{
              'key': 'beneficiary',
              'label': 'National ID (eSignet)',
            },
          ],
        },
        'status': 'success',
      });
    }
    if (path.endsWith('/iam/login')) {
      return _json(<String, Object?>{
        'data': <String, String>{
          'iam': 'beneficiary',
          'redirect_url':
              'https://esignet.test/authorize?response_type=code'
              '&client_id=oan-iam-bene'
              '&redirect_uri=${Uri.encodeQueryComponent('https://bene-iam.test/auth/callback')}'
              '&scope=openid+profile&state=state-1&nonce=nonce-1'
              '&code_challenge=challenge-1&code_challenge_method=S256'
              '&acr_values=${Uri.encodeQueryComponent('mosip:idp:acr:static-code')}',
        },
        'status': 'success',
      });
    }
    if (path.endsWith('/iam/token')) {
      return _json(<String, Object?>{
        'data': <String, Object?>{
          'access_token': 'access-1',
          'expires_in': 3599,
          'iam': 'beneficiary',
          'refresh_token': null,
          'token_type': 'Bearer',
        },
        'status': 'success',
      });
    }
    return _json(<String, Object?>{
      'data': <String, Object?>{
        'first_name': 'IAM User',
        'login_option': 'beneficiary',
        'roles': <String>['OAN Farmer'],
        'user': 'farmer@iam.internal',
        'fayda_id': '0000202611240001',
      },
      'status': 'success',
    });
  }

  http.StreamedResponse _json(Object body) {
    return http.StreamedResponse(
      Stream<List<int>>.value(utf8.encode(jsonEncode(body))),
      200,
    );
  }
}
