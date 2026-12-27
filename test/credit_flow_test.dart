import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:open_agri_net/app/app.dart';
import 'package:open_agri_net/app/providers.dart';
import 'package:open_agri_net/core/constants/api_endpoints.dart';
import 'package:open_agri_net/core/database/app_database.dart';
import 'package:open_agri_net/core/l10n/app_localizations.dart';
import 'package:open_agri_net/core/network/api_client.dart';
import 'package:open_agri_net/core/sync/connectivity_port.dart';
import 'package:open_agri_net/core/sync/remote_sync_client.dart';
import 'package:open_agri_net/core/sync/sync_scheduler.dart';
import 'package:open_agri_net/core/widgets/accessible_tap_target.dart';
import 'package:open_agri_net/features/auth/application/auth_providers.dart';
import 'package:open_agri_net/features/auth/data/local_account.dart';
import 'package:open_agri_net/features/credit/presentation/application_history_page.dart';
import 'package:open_agri_net/features/credit/presentation/application_status_page.dart';
import 'package:open_agri_net/features/credit/presentation/consent_otp_page.dart';
import 'package:open_agri_net/features/credit/presentation/credit_home_page.dart';
import 'package:open_agri_net/features/credit/presentation/credit_information_page.dart';
import 'package:open_agri_net/features/credit/presentation/loan_detail_page.dart';
import 'package:open_agri_net/features/onboarding/application/onboarding_status.dart';

class _Online implements ConnectivityPort {
  @override
  Future<bool> get isOnline async => true;

  @override
  Stream<bool> get onStatusChanged => const Stream<bool>.empty();
}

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

Future<void> _scrollTo(WidgetTester tester, Finder page, Finder target) async {
  await tester.scrollUntilVisible(
    target,
    220,
    scrollable: find.descendant(
      of: page,
      matching: find.byWidgetPredicate(
        (Widget widget) => widget is Scrollable && widget.axis == Axis.vertical,
      ),
    ),
  );
  await tester.pump();
}

Future<void> _flush(WidgetTester tester) async {
  await tester.pump();
  await tester.pump();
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
  testWidgets('credit home opens offers, history, and consent', (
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
          apiClientProvider.overrideWithValue(
            ApiClient(
              client: _ConsentScript(),
              baseUrl: 'https://gateway.test',
            ),
          ),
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

    await tester.tap(find.text('Credit'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Need Loans?'), findsOneWidget);
    expect(find.text('Browse loan offers'), findsOneWidget);
    expect(find.text('Your applications'), findsOneWidget);
    expect(find.text('Manage data sharing'), findsOneWidget);
    expect(find.text('Start application'), findsNothing);
    expect(find.text('Check eligibility'), findsNothing);
    expect(find.text('Your credit score: 682'), findsNothing);

    await tester.tap(find.text('Browse loan offers'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('CBE Smallholder Seed Loan'), findsOneWidget);
    expect(find.text('Consent needed'), findsOneWidget);

    await tester.tap(find.text('CBE Agri Input Finance'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await _flush(tester);
    await _scrollTo(
      tester,
      find.byType(LoanDetailPage),
      find.text('Submit & Request OTP'),
    );
    expect(
      find.text('CBE Agri Input Finance needs your income-data consent.'),
      findsOneWidget,
    );
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Submit & Request OTP'),
          )
          .onPressed,
      isNull,
    );
    await _pop(tester, find.byType(LoanDetailPage));

    await tester.tap(find.text('Seed'));
    await tester.pump();
    expect(find.text('CBE Agri Input Finance'), findsNothing);
    expect(find.text('CBE Smallholder Seed Loan'), findsOneWidget);

    await tester.tap(find.text('CBE Smallholder Seed Loan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await _flush(tester);
    expect(find.text('5,000–25,000 ETB'), findsOneWidget);
    expect(find.text('8.5% p.a.'), findsOneWidget);
    expect(find.text('12 months'), findsOneWidget);
    expect(find.text('Comm. Bank of Ethiopia'), findsOneWidget);
    expect(find.text('Seed loan'), findsOneWidget);
    expect(find.text('Crop Registry'), findsOneWidget);
    expect(find.text('Land Registry'), findsOneWidget);
    await tester.tap(find.text('Crop Registry'));
    await tester.pump();
    await tester.tap(find.text('Land Registry'));
    await tester.pump();
    expect(find.byType(LoanDetailPage), findsOneWidget);
    expect(find.text('Consent management'), findsOneWidget);
    expect(
      find.text('Consent authorisation is required before applying.'),
      findsOneWidget,
    );
    expect(find.text('Specific consent'), findsOneWidget);
    expect(find.text('Credit Assessment'), findsOneWidget);
    expect(find.text('Cluster details'), findsOneWidget);

    await _scrollTo(
      tester,
      find.byType(LoanDetailPage),
      find.byKey(const Key('fayda-id-field')),
    );
    await tester.enterText(find.byKey(const Key('fayda-id-field')), '56789');
    await tester.pump();

    await _scrollTo(
      tester,
      find.byType(LoanDetailPage),
      find.text('Submit & Request OTP'),
    );
    await tester.tap(find.text('Submit & Request OTP'));
    await _flush(tester);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(ConsentOtpPage), findsOneWidget);
    expect(find.text('Enter Verification Code'), findsOneWidget);
    expect(find.text('Resend Code in 1:00'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('otp-field')), '688607');
    await tester.pump();
    await tester.tap(
      find.widgetWithText(FilledButton, 'Verify OTP & Approve Consent'),
    );
    await _flush(tester);
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.byType(ConsentOtpPage), findsNothing);
    expect(find.byType(LoanDetailPage), findsOneWidget);
    expect(find.text('Consent Approved · Farmer Data Pending'), findsOneWidget);
    await _scrollTo(
      tester,
      find.byType(LoanDetailPage),
      find.text('21-12-2026 to 20-01-2027'),
    );
    expect(find.text('Restart Verification'), findsOneWidget);
    await tester.ensureVisible(find.text('Restart Verification'));
    await tester.pump();
    await tester.tap(find.text('Restart Verification'));
    await tester.pump();
    await _scrollTo(
      tester,
      find.byType(LoanDetailPage),
      find.text('Submit & Request OTP'),
    );
    expect(find.text('Submit & Request OTP'), findsOneWidget);
    await tester.tap(find.text('Submit & Request OTP'));
    await _flush(tester);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(ConsentOtpPage), findsOneWidget);
    await tester.enterText(find.byKey(const Key('otp-field')), '688607');
    await tester.pump();
    await tester.tap(
      find.widgetWithText(FilledButton, 'Verify OTP & Approve Consent'),
    );
    await _flush(tester);
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('Consent Approved · Farmer Data Pending'), findsOneWidget);
    await _scrollTo(
      tester,
      find.byType(LoanDetailPage),
      find.text('Fetch Farmer Data'),
    );
    await tester.ensureVisible(find.text('Fetch Farmer Data'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Fetch Farmer Data'));
    await _flush(tester);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Consent Active'), findsOneWidget);
    expect(find.text('View Consent Details'), findsOneWidget);
    expect(find.text('Crop Registry'), findsOneWidget);
    expect(find.text('Land Registry'), findsOneWidget);
    await _scrollTo(
      tester,
      find.byType(LoanDetailPage),
      find.text('View Consent Details'),
    );
    await tester.tap(find.text('View Consent Details'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Consent details'), findsOneWidget);
    expect(find.text('credit-assessment'), findsOneWidget);
    expect(find.text('CROPSOWN_REGISTRY.cluster_details'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await _scrollTo(tester, find.byType(LoanDetailPage), find.text('Continue'));
    await tester.ensureVisible(find.text('Continue'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Credit information'), findsWidgets);
    expect(find.text('17,000 ETB'), findsOneWidget);
    expect(find.text('Seeds'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('requested-amount')), '17000');
    await tester.pump();

    await tester.tap(find.text('Seeds'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Loan Purpose'), findsOneWidget);
    await tester.tap(find.text('Fertilizer'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('Loan Purpose'), findsNothing);
    expect(find.text('Fertilizer'), findsOneWidget);

    await tester.tap(find.text('Submit application'));
    await _flush(tester);
    await tester.pump(const Duration(milliseconds: 700));

    expect(find.byType(ApplicationHistoryPage), findsOneWidget);
    expect(find.text('APP-2026-042'), findsOneWidget);
    await tester.tap(find.text('APP-2026-031'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(ApplicationStatusPage), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(ApplicationStatusPage),
        matching: find.text('CBE Livestock · 5,000 ETB'),
      ),
      findsOneWidget,
    );
    await _pop(tester, find.byType(ApplicationStatusPage));
    await _pop(tester, find.byType(ApplicationHistoryPage));

    expect(find.byType(CreditHomePage), findsOneWidget);
    expect(find.text('Need Loans?'), findsOneWidget);
    expect(find.text('Consent details'), findsNothing);

    await tester.tap(find.text('Your applications'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(ApplicationHistoryPage), findsOneWidget);
    expect(find.text('APP-2026-042'), findsOneWidget);
    await _pop(tester, find.byType(ApplicationHistoryPage));

    expect(find.byType(CreditHomePage), findsOneWidget);
    expect(find.text('Start application'), findsNothing);
    expect(find.text('Browse loan offers'), findsOneWidget);
    expect(find.text('Manage data sharing'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets('credit autofills the Fayda ID saved from eSignet login', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final AppDatabase database = AppDatabase.memory();
    addTearDown(database.close);
    await AccountStore(database).save(
      LocalAccount(
        email: 'farmer@iam.internal',
        fullName: 'IAM User',
        phone: '',
        passwordHash: 'hash',
        faydaId: '0000202611240001',
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          apiClientProvider.overrideWithValue(
            ApiClient(
              client: _ConsentScript(),
              baseUrl: 'https://gateway.test',
            ),
          ),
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

    await tester.tap(find.text('Credit'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Browse loan offers'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('CBE Smallholder Seed Loan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await _flush(tester);
    await tester.pump();

    await _scrollTo(
      tester,
      find.byType(LoanDetailPage),
      find.byKey(const Key('fayda-id-field')),
    );
    expect(
      tester
          .widget<TextFormField>(find.byKey(const Key('fayda-id-field')))
          .controller
          ?.text,
      '0000202611240001',
    );
  });

  testWidgets('an unsubmitted Active application is shown as Draft', (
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
          apiClientProvider.overrideWithValue(
            ApiClient(client: _DraftScript(), baseUrl: 'https://gateway.test'),
          ),
          connectivityPortProvider.overrideWithValue(_Online()),
          remoteSyncClientProvider.overrideWithValue(_UnusedRemote()),
          syncSchedulerProvider.overrideWithValue(_IdleScheduler()),
        ],
        child: const MaterialApp(
          localizationsDelegates: <LocalizationsDelegate<dynamic>>[
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: ApplicationHistoryPage(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await _flush(tester);

    expect(find.text('APP-2026-00544'), findsOneWidget);
    expect(find.text('Draft'), findsOneWidget);
    expect(find.text('Active'), findsNothing);

    await tester.tap(find.text('APP-2026-00544'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await _flush(tester);
    expect(find.byType(ApplicationStatusPage), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(ApplicationStatusPage),
        matching: find.text('Draft'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('save as draft creates the application without submitting it', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final AppDatabase database = AppDatabase.memory();
    addTearDown(database.close);
    final _DraftScript script = _DraftScript();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          apiClientProvider.overrideWithValue(
            ApiClient(client: script, baseUrl: 'https://gateway.test'),
          ),
          connectivityPortProvider.overrideWithValue(_Online()),
          remoteSyncClientProvider.overrideWithValue(_UnusedRemote()),
          syncSchedulerProvider.overrideWithValue(_IdleScheduler()),
        ],
        child: const MaterialApp(
          localizationsDelegates: <LocalizationsDelegate<dynamic>>[
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: CreditInformationPage(
            productId: 'PROD-PB-0271-00278',
            consentRequest: 'mo4ep4fgjf',
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.enterText(find.byKey(const Key('requested-amount')), '25000');
    await tester.pump();
    await tester.tap(find.text('Save as Draft'));
    await _flush(tester);
    await tester.pump(const Duration(milliseconds: 700));
    await _flush(tester);

    expect(script.paths, contains('POST ${ApiEndpoints.proxyApplications}'));
    expect(
      script.paths.where((String path) => path.endsWith('/submit')),
      isEmpty,
    );
    expect(jsonDecode(script.createBody!), <String, Object?>{
      'loan_product': 'PROD-PB-0271-00278',
      'requested_amount': 25000,
      'loan_reason': 'seeds',
      'consent_request': 'mo4ep4fgjf',
    });
    expect(find.byType(ApplicationHistoryPage), findsOneWidget);
    expect(find.text('Draft'), findsOneWidget);
  });
}

class _ConsentScript extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final String path = request.url.path;
    final String body = switch (path) {
      ApiEndpoints.consentFarmers => _farmer,
      ApiEndpoints.consentReasons => _reasons,
      ApiEndpoints.consentAllowedFields => _fields,
      ApiEndpoints.consentRequests => _otp,
      ApiEndpoints.loanBasicProfile => _profile,
      ApiEndpoints.proxyApplications => _created,
      _ =>
        path.endsWith('/farmer-data')
            ? '{"status":"success"}'
            : path.endsWith('/verify-otp')
            ? _verified
            : path.endsWith('/resend-otp')
            ? _otp
            : path.startsWith('${ApiEndpoints.consentRequests}/')
            ? _approval
            : path.endsWith('/submit')
            ? _submitted
            : '{"success":true,"status":"success"}',
    };
    return http.StreamedResponse(
      Stream<List<int>>.value(utf8.encode(body)),
      200,
    );
  }
}

const String _farmer = '''
{
  "data": {
    "farmer": {
      "id": 88,
      "name": "GIRMA TILAHUN BEKELE",
      "phone": "+18289997752"
    }
  },
  "status": "success"
}
''';

const String _otp = '''
{
  "data": {
    "consent_request": "nlafccdlna",
    "masked_phone": "PHONE",
    "otp_expires_at": "2026-12-21T13:17:53.760840Z",
    "transaction_id": "6b52d50a-0d42-447e-96ea-90eedab1c0d0"
  },
  "message": "OTP sent successfully. Proceed to verify OTP.",
  "status": "success"
}
''';

const String _verified = '''
{
  "data": {
    "consent_request": "nlafccdlna",
    "status": "Approved",
    "validity_from": "2026-12-21",
    "validity_to": "2027-01-20"
  },
  "status": "success"
}
''';

const String _reasons = '''
{
  "data": [
    {
      "description": null,
      "id": 1,
      "name": "credit-assessment"
    }
  ],
  "status": "success"
}
''';

const String _fields = '''
{
  "data": [
    {"id": 1, "name": "CROPSOWN_REGISTRY.cluster_details"}
  ],
  "status": "success"
}
''';

const String _approval = '''
{
  "data": {
    "consent_request": "nlafccdlna",
    "data_scopes": ["CROPSOWN_REGISTRY.cluster_details"],
    "purpose": "credit-assessment",
    "status": "Approved",
    "validity_from": "2026-12-21",
    "validity_to": "2027-01-20"
  },
  "status": "success"
}
''';

const String _profile = '''
{
  "data": {
    "consent_request": {
      "data_fetched": true,
      "name": "nlafccdlna",
      "status": "Approved"
    }
  },
  "status": "success"
}
''';

const String _created = '''
{
  "data": {"application_id": "APP-2026-00631"},
  "status": "success"
}
''';

const String _submitted = '''
{
  "data": null,
  "message": "Application submitted successfully",
  "status": "success"
}
''';

class _DraftScript extends http.BaseClient {
  final List<String> paths = <String>[];
  String? createBody;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final String path = request.url.path;
    paths.add('${request.method} $path');
    if (request.method == 'POST' && path == ApiEndpoints.proxyApplications) {
      createBody = request is http.Request ? request.body : null;
    }
    final String body = switch (path) {
      ApiEndpoints.proxyApplications =>
        request.method == 'POST' ? _created : _draftList,
      _ =>
        path.startsWith('${ApiEndpoints.proxyApplications}/')
            ? _draftDetail
            : '{"status":"success"}',
    };
    return http.StreamedResponse(
      Stream<List<int>>.value(utf8.encode(body)),
      200,
    );
  }
}

const String _draftList = '''
{
  "data": [
    {
      "application_id": "APP-2026-00544",
      "bank": "PB-0271",
      "creation": "2026-12-21T17:33:10.087996Z",
      "is_successful": false,
      "is_terminal": false,
      "loan_amount": 25000.0,
      "loan_product": "PROD-PB-0271-00278",
      "loan_product_name": "Agricultural Line of Credit",
      "loan_type": "Input loan (seeds and agrochemicals)",
      "requested_amount": 25000.0,
      "sequence": null,
      "stage_id": null,
      "stage_label": null,
      "status": "Active",
      "submitted_at": null
    }
  ],
  "status": "success"
}
''';

const String _draftDetail = '''
{
  "data": {
    "application_id": "APP-2026-00544",
    "bank": "PB-0271",
    "creation": "2026-12-21T17:33:10.087996Z",
    "loan_amount": 25000.0,
    "loan_product": "PROD-PB-0271-00278",
    "loan_product_name": "Agricultural Line of Credit",
    "loan_type": "Input loan (seeds and agrochemicals)",
    "requested_amount": 25000.0,
    "sequence": null,
    "stage_id": null,
    "stage_label": null,
    "status": "Active",
    "submitted_at": null
  },
  "status": "success"
}
''';
