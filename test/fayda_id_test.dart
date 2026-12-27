import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:open_agri_net/features/auth/data/fayda_id.dart';

void main() {
  test('eSignet payloads yield the Fayda ID from nested fields and JWTs', () {
    expect(
      faydaIdFrom(<String, Object?>{
        'data': <String, Object?>{'fayda_id': '0000202611240001'},
      }),
      '0000202611240001',
    );
    expect(
      faydaIdFrom(<String, Object?>{
        'user': <String, String>{'individual_id': '298389289234'},
      }),
      '298389289234',
    );
    expect(
      faydaIdFromRaw(
        'aaa.${base64Url.encode(utf8.encode('{"fayda_id":"0000202611240001"}'))}.sig',
      ),
      '0000202611240001',
    );
    expect(
      faydaIdFrom(<String, String>{
        'email': 'farmer@iam.internal',
        'user': 'farmer@iam.internal',
      }),
      isEmpty,
    );
  });
}
