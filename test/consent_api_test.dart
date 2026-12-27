import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:open_agri_net/core/constants/api_endpoints.dart';
import 'package:open_agri_net/core/network/api_client.dart';
import 'package:open_agri_net/core/network/api_result.dart';
import 'package:open_agri_net/features/credit/data/consent_api.dart';

void main() {
  test('farmer search uses the catalog proxy', () async {
    final _Script script = _Script();
    final ConsentApi api = ConsentApi(
      ApiClient(client: script, baseUrl: 'https://gateway.test'),
    );

    final ConsentFarmer? farmer = farmerFromConsent(
      (await api.findFarmer('56789')).json,
    );

    expect(script.calls, hasLength(1));
    expect(script.calls[0].method, 'GET');
    expect(script.calls[0].url.host, 'a2c.development.oanstaging.com');
    expect(script.calls[0].url.path, ApiEndpoints.consentFarmers);
    expect(script.calls[0].url.queryParameters['fayda_id'], '56789');
    expect(farmer?.name, 'GIRMA TILAHUN BEKELE');
    expect(farmer?.phone, '+18289997752');
    expect(farmer?.id, '88');
    expect(farmer?.image, 'data:image/png;base64,aGk=');
  });

  test(
    'reasons, fields, consent request, and OTP use the catalog proxy',
    () async {
      final _Script script = _Script();
      final ConsentApi api = ConsentApi(
        ApiClient(client: script, baseUrl: 'https://gateway.test'),
      );

      final List<ConsentReason> reasons = reasonsFromConsent(
        (await api.reasons()).json,
      );
      final List<ConsentField> fields = fieldsFromConsent(
        (await api.allowedFields()).json,
      );
      final ConsentOtpChallenge? challenge = otpChallengeFromConsent(
        (await api.requestConsent(
          faydaId: '0000202611240001',
          consentType: 'specific',
          consentReasonId: 1,
          validityMonths: 1,
          allowedFieldIds: const <int>[1, 2],
        )).json,
      );
      final ConsentOtpChallenge? resent = otpChallengeFromConsent(
        (await api.resendConsentOtp('nlafccdlna')).json,
      );
      final ApiResult verifiedResult = await api.verifyConsentOtp(
        consentRequest: 'nlafccdlna',
        otpCode: '688607',
      );
      final bool verified = otpVerified(verifiedResult.json);
      final String? requestId = consentRequestIdFromResponse(
        verifiedResult.json,
      );
      final ConsentApproval? approval = consentApprovalFromResponse(
        (await api.consentRequest(requestId ?? 'nlafccdlna')).json,
      );
      final bool posted = farmerDataPosted(
        (await api.fetchFarmerData(requestId ?? 'nlafccdlna')).json,
      );
      final bool fetched = farmerDataFetched((await api.basicProfile()).json);

      expect(reasons.single.name, 'credit-assessment');
      expect(reasons.single.id, 1);
      expect(consentReasonLabel(reasons.single.name), 'Credit Assessment');
      expect(fields.single.name, 'CROPSOWN_REGISTRY.cluster_details');
      expect(fields.single.id, 1);
      expect(consentFieldGroup(fields.single.name), 'CROPSOWN REGISTRY');
      expect(consentFieldLabel(fields.single.name), 'Cluster details');
      expect(challenge?.consentRequest, 'nlafccdlna');
      expect(challenge?.maskedPhone, 'PHONE');
      expect(resent?.consentRequest, 'nlafccdlna');
      expect(verified, isTrue);
      expect(requestId, 'nlafccdlna');
      expect(approval?.purpose, 'credit-assessment');
      expect(approval?.validityFrom, '2026-12-21');
      expect(approval?.scopes, contains('FARMER_REGISTRY.family_details'));
      expect(posted, isTrue);
      expect(fetched, isTrue);

      expect(script.calls[0].url.path, ApiEndpoints.consentReasons);
      expect(script.calls[1].url.path, ApiEndpoints.consentAllowedFields);
      expect(script.calls[2].method, 'POST');
      expect(script.calls[2].url.path, ApiEndpoints.consentRequests);
      expect(jsonDecode(script.calls[2].body), <String, Object?>{
        'fayda_id': '0000202611240001',
        'consent_type': 'specific',
        'consent_reason_id': 1,
        'validity_months': 1,
        'allowed_data_field_ids': <int>[1, 2],
      });
      expect(script.calls[3].method, 'POST');
      expect(
        script.calls[3].url.path,
        ApiEndpoints.consentRequestResend('nlafccdlna'),
      );
      expect(script.calls[4].method, 'POST');
      expect(
        script.calls[4].url.path,
        ApiEndpoints.consentRequestVerify('nlafccdlna'),
      );
      expect(jsonDecode(script.calls[4].body), <String, Object?>{
        'otp_code': '688607',
      });
      expect(script.calls[5].method, 'GET');
      expect(
        script.calls[5].url.path,
        ApiEndpoints.consentRequest('nlafccdlna'),
      );
      expect(script.calls[6].method, 'POST');
      expect(
        script.calls[6].url.path,
        ApiEndpoints.consentRequestFarmerData('nlafccdlna'),
      );
      expect(script.calls[7].method, 'GET');
      expect(script.calls[7].url.path, ApiEndpoints.loanBasicProfile);
      expect(script.calls[7].url.queryParameters['include_consent_data'], '1');
      expect(script.calls[0].url.host, 'a2c.development.oanstaging.com');
    },
  );

  test('a failed lookup does not invent a farmer', () {
    expect(
      farmerFromConsent(<String, Object?>{
        'status': 'error',
        'message': 'Farmer not found.',
      }),
      isNull,
    );
    expect(otpVerified(<String, Object?>{'status': 'success'}), isFalse);
  });
}

class _Script extends http.BaseClient {
  final List<http.Request> calls = <http.Request>[];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final http.Request sent = request as http.Request;
    calls.add(sent);
    final String path = sent.url.path;
    final String body = switch (path) {
      ApiEndpoints.consentFarmers => _farmer,
      ApiEndpoints.consentReasons => _reasons,
      ApiEndpoints.consentAllowedFields => _fields,
      ApiEndpoints.consentRequests => _otp,
      ApiEndpoints.loanBasicProfile => _profile,
      _ =>
        path.endsWith('/farmer-data')
            ? '{"status":"success"}'
            : path.endsWith('/verify-otp')
            ? _verified
            : path.endsWith('/resend-otp')
            ? _otp
            : path.startsWith('${ApiEndpoints.consentRequests}/')
            ? _approval
            : _verified,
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
      "mobile": null,
      "name": "GIRMA TILAHUN BEKELE",
      "phone": "+18289997752",
      "type": "FIN",
      "profile_image_url": "data:image/png;base64,aGk="
    }
  },
  "message": "Farmer found successfully.",
  "status": "success"
}
''';

const String _otp = '''
{
  "data": {
    "consent_request": "nlafccdlna",
    "masked_phone": "PHONE",
    "otp_expires_at": "2026-12-21T11:16:51.588109Z",
    "transaction_id": "f47f56c6-73a6-4ebf-8ddb-25d4b0e7b931"
  },
  "message": "OTP sent successfully. Proceed to verify OTP.",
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
    {
      "allowed_purposes": ["credit-assessment"],
      "data_controller": "aggregation_layer",
      "id": 1,
      "max_validity_duration": "P30D",
      "name": "CROPSOWN_REGISTRY.cluster_details"
    }
  ],
  "status": "success"
}
''';

const String _verified = '''
{
  "data": {
    "consent_request": "nlafccdlna",
    "lead_id": null,
    "openg2p_consent_id": "f93c5948-d316-49fb-a130-06b8ab4777e6",
    "status": "Approved",
    "transaction_id": "f47f56c6-73a6-4ebf-8ddb-25d4b0e7b931",
    "validity_from": "2026-12-21",
    "validity_to": "2027-01-20"
  },
  "message": "Consent approved. Proceed to fetch the farmer's data.",
  "status": "success"
}
''';

const String _approval = '''
{
  "data": {
    "consent_receipt": null,
    "consent_request": "nlafccdlna",
    "data_fetched_at": null,
    "data_scopes": [
      "CROPSOWN_REGISTRY.cluster_details",
      "FARMER_REGISTRY.family_details"
    ],
    "lead_id": null,
    "next_step": "fetch_farmer_data",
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
      "farmer_fayda_id": "0000202611240001",
      "name": "nlafccdlna",
      "otp_verified": true,
      "status": "Approved"
    },
    "first_name": "Blen"
  },
  "status": "success"
}
''';
