import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../../app/providers.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/io_json_client.dart';
import '../data/auth_api.dart';
import '../data/local_account.dart';
import 'auth_repository.dart';
import 'farmer_session.dart';

final apiClientProvider = Provider<ApiClient>((Ref ref) {
  ref.keepAlive();
  final http.Client client = IoJsonClient();
  ref.onDispose(client.close);
  return ApiClient(
    client: client,
    baseUrl: ApiEndpoints.baseUrl,
    credentials: ref.watch(accountStoreProvider),
    onUnauthorized: () {
      unawaited(ref.read(sessionOutProvider.notifier).expire());
    },
  );
});

final authGatewayProvider = Provider<AuthGateway>((Ref ref) {
  return AuthRepository(
    api: AuthApi(ref.watch(apiClientProvider)),
    accounts: ref.watch(accountStoreProvider),
    connectivity: ref.watch(connectivityPortProvider),
  );
});

final sessionOutProvider = NotifierProvider<SessionOutNotifier, bool>(
  SessionOutNotifier.new,
);

class SessionOutNotifier extends Notifier<bool> {
  bool _busy = false;

  @override
  bool build() => false;

  Future<void> expire() async {
    if (_busy || !ref.read(farmerSessionProvider)) {
      return;
    }
    _busy = true;
    try {
      await ref.read(accountStoreProvider).clearSecrets();
      await ref.read(farmerSessionProvider.notifier).signOut();
      ref.read(sessionExpiredProvider.notifier).mark();
    } finally {
      _busy = false;
    }
  }
}
