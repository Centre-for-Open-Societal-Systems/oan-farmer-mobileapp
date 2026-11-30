import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_agri_net/app/app.dart';
import 'package:open_agri_net/app/providers.dart';
import 'package:open_agri_net/core/database/app_database.dart';
import 'package:open_agri_net/core/sync/connectivity_port.dart';
import 'package:open_agri_net/core/sync/remote_sync_client.dart';
import 'package:open_agri_net/core/sync/sync_scheduler.dart';
import 'package:open_agri_net/features/market/presentation/commodity_page.dart';
import 'package:open_agri_net/features/market/presentation/marketplaces_page.dart';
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

void main() {
  testWidgets('market prices filter and open a grade', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final AppDatabase database = AppDatabase.memory();
    addTearDown(database.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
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

    await tester.tap(find.text('Market'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Market Place'), findsOneWidget);
    expect(
      find.text('Buy quality farm inputs and sell your produce'),
      findsOneWidget,
    );
    expect(find.text('Sell produce'), findsNothing);
    expect(find.text('View cart'), findsNothing);
    expect(find.text('Browse Markets'), findsOneWidget);
    expect(find.text('White Teff'), findsWidgets);
    expect(find.text('7,800'), findsWidgets);

    await tester.ensureVisible(find.text('Oilseeds'));
    await tester.pump();
    await tester.tap(find.text('Oilseeds'));
    await tester.pump();
    expect(find.text('Sesame'), findsOneWidget);
    expect(find.text('White Teff'), findsNothing);

    await tester.ensureVisible(find.text('All'));
    await tester.pump();
    await tester.tap(find.text('All').first);
    await tester.pump();
    await tester.ensureVisible(find.text('Livestock'));
    await tester.pump();
    await tester.tap(find.text('Livestock'));
    await tester.pump();
    expect(find.text('Ox (local)'), findsOneWidget);
    expect(find.text('ETB/head'), findsWidgets);

    await tester.ensureVisible(find.text('Crops'));
    await tester.pump();
    await tester.tap(find.text('Crops'));
    await tester.pump();
    await tester.ensureVisible(find.text('White Teff'));
    await tester.pump();
    await tester.tap(find.text('White Teff').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('PRODUCER PRICE · ADAMA'), findsOneWidget);
    expect(
      find.text('Range 7,600 – 8,000 · Price from 12 Nov 2026'),
      findsOneWidget,
    );

    Navigator.of(tester.element(find.byType(CommodityPage))).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Market Place'), findsOneWidget);
    await tester.drag(find.byType(ListView).first, const Offset(0, 800));
    await tester.pump();

    await tester.ensureVisible(find.text('Browse Markets'));
    await tester.pump();
    await tester.tap(find.text('Browse Markets'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Markets'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(MarketplacesPage),
        matching: find.text('Adama'),
      ),
      findsWidgets,
    );
    expect(
      find.descendant(
        of: find.byType(MarketplacesPage),
        matching: find.text('Bahir Dar'),
      ),
      findsOneWidget,
    );

    final Finder amhara = find.descendant(
      of: find.byType(MarketplacesPage),
      matching: find.text('Amhara'),
    );
    await tester.ensureVisible(amhara);
    await tester.pump();
    await tester.tap(amhara);
    await tester.pump();
    expect(
      find.descendant(
        of: find.byType(MarketplacesPage),
        matching: find.text('Bahir Dar'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(MarketplacesPage),
        matching: find.text('Adama'),
      ),
      findsNothing,
    );

    await tester.tap(
      find.descendant(
        of: find.byType(MarketplacesPage),
        matching: find.byIcon(Icons.arrow_back),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    await tester.drag(find.byType(ListView).first, const Offset(0, -1600));
    await tester.pump();
    await tester.ensureVisible(find.text('My Harvest'));
    await tester.pump();
    await tester.tap(find.text('My Harvest'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Lume Teff Cluster'), findsOneWidget);
    expect(find.text('Listed by FCU'), findsOneWidget);

    await tester.tap(find.text('Listed by FCU'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('OAN-LOT-24117'), findsOneWidget);
    expect(find.text('7,800 ETB/qt'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });
}
