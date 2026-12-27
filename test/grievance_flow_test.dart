import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:open_agri_net/core/l10n/app_localizations.dart';
import 'package:open_agri_net/core/network/api_client.dart';
import 'package:open_agri_net/features/auth/application/auth_providers.dart';
import 'package:open_agri_net/app/app.dart';
import 'package:open_agri_net/app/providers.dart';
import 'package:open_agri_net/core/database/app_database.dart';
import 'package:open_agri_net/core/sync/connectivity_port.dart';
import 'package:open_agri_net/core/sync/remote_sync_client.dart';
import 'package:open_agri_net/core/sync/sync_scheduler.dart';
import 'package:open_agri_net/core/widgets/accessible_tap_target.dart';
import 'package:open_agri_net/core/widgets/app_button.dart';
import 'package:open_agri_net/core/widgets/app_choice_chip.dart';
import 'package:open_agri_net/core/widgets/option_row.dart';
import 'package:open_agri_net/features/grievances/data/grievance_files.dart';
import 'package:open_agri_net/features/grievances/presentation/grievance_detail_page.dart';
import 'package:open_agri_net/features/grievances/presentation/grievance_voice_note.dart';
import 'package:open_agri_net/features/grievances/presentation/submit_grievance_page.dart';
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

class _Online implements ConnectivityPort {
  @override
  Future<bool> get isOnline async => true;

  @override
  Stream<bool> get onStatusChanged => const Stream<bool>.empty();
}

class _Hang extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    return Completer<http.StreamedResponse>().future;
  }
}

Future<void> _pop(WidgetTester tester, Finder page) async {
  await tester.tap(
    find.descendant(of: page, matching: find.byType(AccessibleTapTarget)).first,
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 700));
  expect(page, findsNothing);
}

void main() {
  testWidgets('grievances filter, submit, and track by reference', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 900);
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

    await tester.scrollUntilVisible(find.text('Grievances'), 200);
    await tester.tap(find.text('Grievances'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Unauthorized data sharing'), findsNothing);
    expect(find.text('Seed batch germination'), findsNothing);
    expect(find.text('No grievances yet'), findsOneWidget);

    await tester.tap(find.text('Submit Grievance').last);
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Submitter Identity'), findsOneWidget);
    expect(find.text('Individual Farmer'), findsOneWidget);
    expect(find.text('Mobile App'), findsOneWidget);
    expect(find.text('Enter full name'), findsOneWidget);
    expect(find.text('+19-3456678990'), findsOneWidget);
    expect(find.text('Enter email'), findsOneWidget);

    await tester.tap(find.text('Individual Farmer'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Submitter Type'), findsOneWidget);
    await tester.tap(find.text('Cooperative'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('ORGANISATION NAME'), findsOneWidget);
    expect(find.text('TOTAL NUMBER OF MEMBERS'), findsOneWidget);
    await tester.tap(find.text('Cooperative'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Individual Farmer'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('Enter full name'), findsOneWidget);

    await tester.tap(find.text('Mobile App'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Submission Channel'), findsOneWidget);
    expect(find.text('Development Agent Assisted'), findsOneWidget);
    expect(find.text('IVR Helpline'), findsOneWidget);
    expect(find.text('Mobile Call'), findsOneWidget);
    expect(find.text('Web Portal'), findsOneWidget);
    await tester.tap(find.widgetWithText(OptionRow, 'Mobile App'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));

    await tester.enterText(find.byType(TextFormField).at(0), 'Abebe');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      '1234567890123456',
    );
    await tester.enterText(find.byType(TextFormField).at(3), 'abebe@gmail.com');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    await tester.ensureVisible(find.text('Save & Continue'));
    await tester.tap(find.text('Save & Continue'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Grievance Details'), findsOneWidget);
    expect(find.text('Voice recording'), findsOneWidget);
    expect(find.text('Record voice note'), findsOneWidget);
    expect(find.text('Credit'), findsOneWidget);
    expect(find.text('Collateral Release Delay'), findsOneWidget);
    expect(find.text('Addis Ababa'), findsOneWidget);
    expect(find.text('Akaki Kality'), findsOneWidget);
    expect(find.text('Kebele 01'), findsOneWidget);
    expect(find.text('Select zone'), findsOneWidget);

    await tester.tap(find.text('Credit'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Schemes'), findsOneWidget);
    await tester.tap(find.widgetWithText(OptionRow, 'Markets'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.byType(SubmitGrievancePage), findsOneWidget);
    expect(find.text('Markets'), findsOneWidget);

    await tester.tap(find.text('Cooperative Payment Withheld'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      find.text('Types available for the Markets category'),
      findsOneWidget,
    );
    await tester.tap(find.text('Price Reporting Dispute'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));

    await tester.tap(find.text('Addis Ababa'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Oromia'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('Adama'), findsOneWidget);

    await tester.tap(find.text('Adama'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Woreda · Oromia'), findsOneWidget);
    await tester.tap(find.text('Bishoftu'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));

    await tester.enterText(
      find.byType(TextFormField).at(1),
      'Late price board',
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    final Finder formList = find.descendant(
      of: find.byType(SubmitGrievancePage),
      matching: find.byType(ListView),
    );
    final Finder formScroll = find.descendant(
      of: formList,
      matching: find.byWidgetPredicate(
        (Widget widget) =>
            widget is Scrollable &&
            axisDirectionToAxis(widget.axisDirection) == Axis.vertical,
      ),
    );
    await tester.scrollUntilVisible(
      find.text('Save & Continue'),
      250,
      scrollable: formScroll,
    );
    await tester.ensureVisible(find.text('Save & Continue'));
    await tester.pump();
    await tester.tap(find.text('Save & Continue'));
    await tester.pump();
    await tester.pump();
    tester.state<ScrollableState>(formScroll).position.jumpTo(0);
    await tester.pump();
    await tester.scrollUntilVisible(
      find.text('Your ticket will be issued when you submit'),
      -250,
      scrollable: formScroll,
    );
    expect(
      find.text('Your ticket will be issued when you submit'),
      findsOneWidget,
    );
    expect(find.text('Abebe'), findsOneWidget);
    expect(find.text('Late price board'), findsOneWidget);
    expect(find.text('No file attached'), findsOneWidget);
    expect(find.text('Edit identity'), findsNothing);
    expect(find.text('Edit details'), findsNothing);
    await tester.tap(find.text('Grievance Details'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Grievance Details'), findsOneWidget);
    expect(find.text('Late price board'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Save & Continue'),
      250,
      scrollable: formScroll,
    );
    await tester.ensureVisible(find.text('Save & Continue'));
    await tester.pump();
    await tester.tap(find.text('Save & Continue'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    tester.state<ScrollableState>(formScroll).position.jumpTo(0);
    await tester.pump();
    await tester.scrollUntilVisible(
      find.text('Your ticket will be issued when you submit'),
      -250,
      scrollable: formScroll,
    );
    final Finder submit = find.widgetWithText(AppButton, 'Submit Grievance');
    await tester.scrollUntilVisible(submit, 250, scrollable: formScroll);
    await tester.ensureVisible(submit);
    await tester.pump();
    await tester.tap(submit);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.byType(SubmitGrievancePage), findsNothing);
    expect(find.text('Late price board'), findsOneWidget);
    expect(find.text('We are here to help!'), findsOneWidget);

    await tester.ensureVisible(find.widgetWithText(AppChoiceChip, 'Submitted'));
    await tester.tap(find.widgetWithText(AppChoiceChip, 'Submitted'));
    await tester.pump();
    expect(find.text('Late price board'), findsOneWidget);

    await tester.tap(find.text('Late price board'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('OROM-BISH-CRED-12346'), findsOneWidget);
    expect(find.text('Late price board'), findsWidgets);
    expect(
      find.text('Synced with the national Grievance Service.'),
      findsOneWidget,
    );
    await _pop(tester, find.byType(GrievanceDetailPage));

    await tester.drag(find.byType(ListView).last, const Offset(0, -400));
    await tester.pump();
    await tester.tap(find.text('Track Grievance').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Track by reference'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'OROM-BISH-CRED-12346');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    await tester.tap(find.text('Track'));
    await tester.pump();
    expect(find.text('Submitted'), findsWidgets);
    expect(find.text('14 Oct 2026'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets('grievance list shimmers until the service answers', (
    WidgetTester tester,
  ) async {
    final AppDatabase database = AppDatabase.memory();
    addTearDown(database.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          apiClientProvider.overrideWith((Ref ref) {
            return ApiClient(client: _Hang(), baseUrl: 'https://example.test');
          }),
          connectivityPortProvider.overrideWithValue(_Online()),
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
    await tester.scrollUntilVisible(find.text('Grievances'), 200);
    await tester.tap(find.text('Grievances'));
    await tester.pump();
    await tester.pump();

    expect(find.byKey(const Key('grievance-list-shimmer')), findsOneWidget);
    expect(find.text('Unauthorized data sharing'), findsNothing);
    expect(find.text('Seed batch germination'), findsNothing);
    expect(find.text('No grievances yet'), findsNothing);

    await tester.pump(const Duration(seconds: 40));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets('a saved voice note can be seen and played before submit', (
    WidgetTester tester,
  ) async {
    final Uint8List clip = grievanceWavFromPcm(
      Uint8List(16000),
      sampleRate: 8000,
      channels: 1,
    );
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: <LocalizationsDelegate<dynamic>>[
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: GrievanceVoiceNote(
            listenOnly: true,
            clip: null,
            seconds: 3,
            fileName: 'voice-note-20261221-223800.wav',
          ),
        ),
      ),
    );
    expect(find.text('Record voice note'), findsNothing);
    expect(find.byIcon(Icons.play_arrow), findsNothing);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: GrievanceVoiceNote(
            listenOnly: true,
            clip: clip,
            seconds: 3,
            fileName: 'voice-note-20261221-223800.wav',
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('voice-note-20261221-223800.wav'), findsOneWidget);
    expect(find.byIcon(Icons.play_arrow), findsOneWidget);
    expect(find.text('0:00 / 0:03'), findsOneWidget);
    expect(find.text('Delete'), findsNothing);
    expect(find.text('Record voice note'), findsNothing);
  });
}
