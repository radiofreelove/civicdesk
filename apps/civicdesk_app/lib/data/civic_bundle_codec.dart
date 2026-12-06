import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

/// `.civicbundle` wire constants, byte-compatible with the web vault
/// (`src/client/vault_packet.ts`) so a bundle saved on one surface opens on
/// the other.
const String civicBundleFormat = 'civicbundle-v1';
const int civicBundleVersion = 1;
const int civicBundlePbkdf2Iterations = 600000;

/// Upper bound on imported iterations so a crafted file cannot freeze the app.
const int civicBundleMaxIterations = 10000000;
const int civicBundleSaltBytes = 16;
const int civicBundleIvBytes = 12;
const int _gcmTagBytes = 16;

/// Decrypted `.civicbundle` contents (form facts only, never routing state).
class CivicBundlePayload {
  const CivicBundlePayload({
    required this.facts,
    this.omittedOptionalIds = const {},
    this.benefitDeeming,
  });

  final Map<String, String> facts;
  final Set<String> omittedOptionalIds;
  final bool? benefitDeeming;
}

/// Thrown when a passphrase, file, or parameter set is rejected.
class CivicBundleException implements Exception {
  const CivicBundleException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// AES-256-GCM + PBKDF2-SHA256 (600,000 iterations) encryption of the RAM-only
/// vault, entirely on-device with no network or persistent storage.
class CivicBundleCodec {
  CivicBundleCodec({Random? random}) : _random = random ?? Random.secure();

  final Random _random;

  Uint8List _randomBytes(int n) =>
      Uint8List.fromList(List<int>.generate(n, (_) => _random.nextInt(256)));

  Future<SecretKey> _deriveKey(
    String passphrase,
    List<int> salt,
    int iterations,
  ) {
    final kdf = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: iterations,
      bits: 256,
    );
    return kdf.deriveKeyFromPassword(password: passphrase, nonce: salt);
  }

  /// Returns the pretty-printed JSON text of an encrypted bundle.
  Future<String> encrypt(String passphrase, CivicBundlePayload payload) async {
    if (passphrase.trim().length < 8) {
      throw const CivicBundleException(
        'Passphrase must be at least 8 characters.',
      );
    }
    final salt = _randomBytes(civicBundleSaltBytes);
    final iv = _randomBytes(civicBundleIvBytes);
    final plain = utf8.encode(
      jsonEncode({
        'format': civicBundleFormat,
        'facts': {
          for (final e in payload.facts.entries)
            if (e.value.isNotEmpty) e.key: e.value,
        },
        'omitted': payload.omittedOptionalIds.toList(),
        'benefit_deeming': payload.benefitDeeming,
      }),
    );
    SecretKey? key;
    try {
      key = await _deriveKey(
        passphrase,
        salt,
        civicBundlePbkdf2Iterations,
      );
      final box = await AesGcm.with256bits().encrypt(
        plain,
        secretKey: key,
        nonce: iv,
      );
      // WebCrypto AES-GCM output is ciphertext || 128-bit tag.
      final combined = Uint8List.fromList([
        ...box.cipherText,
        ...box.mac.bytes,
      ]);
      return const JsonEncoder.withIndent('  ').convert({
        'format': civicBundleFormat,
        'version': civicBundleVersion,
        'kdf': 'PBKDF2-SHA256',
        'iterations': civicBundlePbkdf2Iterations,
        'cipher': 'AES-256-GCM',
        'salt_b64': base64Encode(salt),
        'iv_b64': base64Encode(iv),
        'ciphertext_b64': base64Encode(combined),
      });
    } finally {
      key?.destroy();
      plain.fillRange(0, plain.length, 0);
    }
  }

  /// Validates and decrypts bundle JSON text.
  Future<CivicBundlePayload> decrypt(
    String bundleJson,
    String passphrase,
  ) async {
    if (passphrase.isEmpty) {
      throw const CivicBundleException(
        'Enter the passphrase to unlock this bundle.',
      );
    }
    Object? parsed;
    try {
      parsed = jsonDecode(bundleJson);
    } on FormatException {
      throw const CivicBundleException('Invalid .civicbundle JSON file.');
    }
    if (parsed is! Map<String, dynamic> ||
        parsed['format'] != civicBundleFormat) {
      throw const CivicBundleException(
        'Unsupported .civicbundle format version.',
      );
    }
    if (parsed['kdf'] != 'PBKDF2-SHA256' ||
        parsed['cipher'] != 'AES-256-GCM' ||
        parsed['iterations'] is! int ||
        (parsed['iterations'] as int) < civicBundlePbkdf2Iterations ||
        (parsed['iterations'] as int) > civicBundleMaxIterations) {
      throw const CivicBundleException(
        'Unsupported or downgraded .civicbundle parameters.',
      );
    }
    final Uint8List salt;
    final Uint8List iv;
    final Uint8List combined;
    try {
      salt = base64Decode(parsed['salt_b64'] as String);
      iv = base64Decode(parsed['iv_b64'] as String);
      combined = base64Decode(parsed['ciphertext_b64'] as String);
    } on Object {
      throw const CivicBundleException(
        'This .civicbundle file is damaged and cannot be opened.',
      );
    }
    if (salt.length != civicBundleSaltBytes ||
        iv.length != civicBundleIvBytes ||
        combined.length < _gcmTagBytes) {
      throw const CivicBundleException(
        'This .civicbundle file is damaged and cannot be opened.',
      );
    }
    final key = await _deriveKey(passphrase, salt, parsed['iterations'] as int);
    List<int>? plain;
    try {
      try {
        plain = await AesGcm.with256bits().decrypt(
          SecretBox(
            combined.sublist(0, combined.length - _gcmTagBytes),
            nonce: iv,
            mac: Mac(combined.sublist(combined.length - _gcmTagBytes)),
          ),
          secretKey: key,
        );
      } on SecretBoxAuthenticationError {
        throw const CivicBundleException('Wrong passphrase or tampered bundle.');
      }
      final decoded = jsonDecode(utf8.decode(plain));
      if (decoded is! Map<String, dynamic> ||
          decoded['format'] != civicBundleFormat ||
          decoded['facts'] is! Map) {
        throw const CivicBundleException(
          'Invalid inner .civicbundle structure.',
        );
      }
      final facts = <String, String>{
        for (final e in (decoded['facts'] as Map).entries)
          if (e.key is String && e.value is String)
            e.key as String: e.value as String,
      };
      final omitted = <String>{
        for (final o in (decoded['omitted'] as List? ?? const []))
          if (o is String) o,
      };
      final deeming = decoded['benefit_deeming'];
      return CivicBundlePayload(
        facts: facts,
        omittedOptionalIds: omitted,
        benefitDeeming: deeming is bool ? deeming : null,
      );
    } on FormatException {
      throw const CivicBundleException('Invalid inner .civicbundle structure.');
    } finally {
      key.destroy();
      if (plain != null) {
        try {
          plain.fillRange(0, plain.length, 0);
        } on UnsupportedError {
          // Ignore unmodifiable list implementations if any platform returns one.
        }
      }
    }
  }
}
