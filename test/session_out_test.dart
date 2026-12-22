import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:open_agri_net/app/app.dart';
import 'package:open_agri_net/app/providers.dart';
import 'package:open_agri_net/core/database/app_database.dart';
import 'package:open_agri_net/core/network/api_client.dart';
import 'package:open_agri_net/core/sync/connectivity_port.dart';
import 'package:open_agri_net/core/sync/remote_sync_client.dart';
import 'package:open_agri_net/core/sync/sync_scheduler.dart';
import 'package:open_agri_net/features/auth/application/auth_providers.dart';
import 'package:open_agri_net/features/auth/presentation/esignet_sign_in_page.dart';
import 'package:open_agri_net/features/onboarding/application/onboarding_status.dart';

class _Offline implements ConnectivityPort {
  @override
  Future<bool> get isOnline async => false;

  @override
  Stream<bool> get onStatusChanged => const Stream<bool>.empty();
}

class _UnusedRemote implements RemoteSyncClient {
  @override
  bool get isConfigured => false;

  @override
  Future<List<SyncItemResult>?> pushBatch(List<OutboxEntry> batch) async {
    return null;
  }
}

class _IdleScheduler implements SyncScheduler {
  @override
  Future<void> enqueue() async {}
}

class _Unauthorized extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    return http.StreamedResponse(
      Stream<List<int>>.value(utf8.encode('{"message":"Unauthorized"}')),
      401,
    );
  }
}

void main() {
  testWidgets('a signed-in 401 shows session out and the sign-in screen', (
    WidgetTester tester,
  ) async {
    final AppDatabase database = AppDatabase.memory();
    addTearDown(database.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          apiClientProvider.overrideWith((Ref ref) {
            return ApiClient(
              client: _Unauthorized(),
              baseUrl: 'https://example.test',
              onUnauthorized: () {
                ref.read(sessionOutProvider.notifier).expire();
              },
            );
          }),
          connectivityPortProvider.overrideWithValue(_Offline()),
          remoteSyncClientProvider.overrideWithValue(_UnusedRemote()),
          syncSchedulerProvider.overrideWithValue(_IdleScheduler()),
          onboardingCompletedProvider.overrideWithBuild(
            (Ref ref, OnboardingNotifier notifier) => true,
          ),
        ],
        child: const OpenAgriApp(),
      ),
    );
    await tester.pump();
    expect(find.text('Welcome back, Abebe!'), findsOneWidget);

    final ProviderContainer container = ProviderScope.containerOf(
      tester.element(find.byType(OpenAgriApp)),
    );
    await container.read(apiClientProvider).get('/api/proxy/v1/me/profile');
    for (int i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      if (find.text('Session out').evaluate().isNotEmpty) {
        break;
      }
    }

    expect(find.text('Session out'), findsOneWidget);
    expect(find.text('Your session has ended. Sign in again.'), findsOneWidget);
    expect(find.byType(EsignetSignInPage), findsOneWidget);

    await tester.tap(find.text('Sign in'));
    await tester.pump();
    expect(find.text('Session out'), findsNothing);
    expect(find.byType(EsignetSignInPage), findsOneWidget);
  });
}
