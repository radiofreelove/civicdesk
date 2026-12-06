import 'dart:convert';

import 'package:civicdesk_app/data/civic_bundle_codec.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CivicBundleCodec (.civicbundle parity with web vault)', () {
    final codec = CivicBundleCodec();

    test('round-trips facts with web-compatible parameters', () async {
      final json = await codec.encrypt(
        'correct horse battery',
        const CivicBundlePayload(
          facts: {'applicant_full_name': 'Alex Rivera', 'empty_line': ''},
          omittedOptionalIds: {'optional_phone'},
          benefitDeeming: true,
        ),
      );
      final outer = jsonDecode(json) as Map<String, dynamic>;
      expect(outer['format'], 'civicbundle-v1');
      expect(outer['kdf'], 'PBKDF2-SHA256');
      expect(outer['cipher'], 'AES-256-GCM');
      expect(outer['iterations'], 600000);
      expect(base64Decode(outer['salt_b64'] as String).length, 16);
      expect(base64Decode(outer['iv_b64'] as String).length, 12);
      expect(json, isNot(contains('Alex Rivera')));

      final back = await codec.decrypt(json, 'correct horse battery');
      expect(back.facts, {'applicant_full_name': 'Alex Rivera'});
      expect(back.omittedOptionalIds, {'optional_phone'});
      expect(back.benefitDeeming, isTrue);
    });

    test('rejects short passphrases, wrong passphrases, and downgrades', () async {
      await expectLater(
        codec.encrypt('short', const CivicBundlePayload(facts: {})),
        throwsA(isA<CivicBundleException>()),
      );
      final json = await codec.encrypt(
        'correct horse battery',
        const CivicBundlePayload(facts: {'a': 'b'}),
      );
      await expectLater(
        codec.decrypt(json, 'wrong passphrase!'),
        throwsA(isA<CivicBundleException>()),
      );
      final downgraded = (jsonDecode(json) as Map<String, dynamic>)
        ..['iterations'] = 1000;
      await expectLater(
        codec.decrypt(jsonEncode(downgraded), 'correct horse battery'),
        throwsA(isA<CivicBundleException>()),
      );
      final huge = (jsonDecode(json) as Map<String, dynamic>)
        ..['iterations'] = 50000000;
      await expectLater(
        codec.decrypt(jsonEncode(huge), 'correct horse battery'),
        throwsA(isA<CivicBundleException>()),
      );
      final badSalt = (jsonDecode(json) as Map<String, dynamic>)
        ..['salt_b64'] = 'AAAA';
      await expectLater(
        codec.decrypt(jsonEncode(badSalt), 'correct horse battery'),
        throwsA(
          isA<CivicBundleException>().having(
            (e) => e.message,
            'message',
            equals('This .civicbundle file is damaged and cannot be opened.'),
          ),
        ),
      );

      final nullDeemingJson = await codec.encrypt(
        'correct horse battery',
        const CivicBundlePayload(
          facts: {'applicant_full_name': 'José García'},
          benefitDeeming: null,
        ),
      );
      final nullDeemingBack = await codec.decrypt(
        nullDeemingJson,
        'correct horse battery',
      );
      expect(nullDeemingBack.benefitDeeming, isNull);
      expect(nullDeemingBack.facts, {'applicant_full_name': 'José García'});
    });
  });
}
