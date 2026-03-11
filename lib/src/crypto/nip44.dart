import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:convert/convert.dart';
import 'package:crypto/crypto.dart' as crypto;
import 'package:pointycastle/export.dart';

/// NIP-44: Versioned Encrypted Payloads.
///
/// Implements version 2 of the NIP-44 encryption scheme:
/// - secp256k1 ECDH for shared secret
/// - HKDF-SHA256 for key derivation
/// - ChaCha20 (IETF) for encryption
/// - HMAC-SHA256 for authentication
/// - Custom padding scheme
class Nip44 {
  const Nip44._();

  static const int version = 2;
  static const int _minPlaintextSize = 1;
  static const int _maxPlaintextSize = 65535;

  /// Encrypt a plaintext message.
  ///
  /// [privateKey] is the sender's private key (hex).
  /// [publicKey] is the recipient's public key (hex).
  /// [plaintext] is the message to encrypt.
  static String encrypt(String privateKey, String publicKey, String plaintext) {
    final conversationKey = getConversationKey(privateKey, publicKey);
    return encryptWithConversationKey(conversationKey, plaintext);
  }

  /// Decrypt a NIP-44 encrypted message.
  ///
  /// [privateKey] is the recipient's private key (hex).
  /// [publicKey] is the sender's public key (hex).
  /// [payload] is the base64-encoded encrypted payload.
  static String decrypt(String privateKey, String publicKey, String payload) {
    final conversationKey = getConversationKey(privateKey, publicKey);
    return decryptWithConversationKey(conversationKey, payload);
  }

  /// Compute the conversation key between two parties.
  ///
  /// This key is stable regardless of who is sender/receiver.
  static Uint8List getConversationKey(String privateKey, String publicKey) {
    final params = ECDomainParameters('secp256k1');
    final d = BigInt.parse(privateKey, radix: 16);

    // Decode x-only pubkey
    final pubBytes = hex.decode('02$publicKey');
    final Q = params.curve.decodePoint(pubBytes);
    final sharedPoint = Q! * d;
    final sharedX = sharedPoint!.x!.toBigInteger()!;
    final sharedXBytes = _bigIntToBytes(sharedX, 32);

    // HKDF-extract with salt "nip44-v2"
    return _hkdfExtract(utf8.encode('nip44-v2'), sharedXBytes);
  }

  /// Encrypt with a pre-computed conversation key.
  static String encryptWithConversationKey(
    Uint8List conversationKey,
    String plaintext,
  ) {
    final plaintextBytes = utf8.encode(plaintext);
    if (plaintextBytes.length < _minPlaintextSize ||
        plaintextBytes.length > _maxPlaintextSize) {
      throw ArgumentError(
        'Plaintext size must be between $_minPlaintextSize and $_maxPlaintextSize bytes',
      );
    }

    // Generate random nonce
    final random = Random.secure();
    final nonce = Uint8List.fromList(
      List<int>.generate(32, (_) => random.nextInt(256)),
    );

    // Derive message keys
    final keys = _deriveMessageKeys(conversationKey, nonce);

    // Pad the plaintext
    final padded = _pad(plaintextBytes);

    // Encrypt with ChaCha20
    final ciphertext = _chacha20Encrypt(
      keys.chachaKey,
      keys.chachaNonce,
      padded,
    );

    // Compute HMAC
    final hmacInput = BytesBuilder()
      ..add(nonce)
      ..add(ciphertext);
    final mac = _hmacSha256(keys.hmacKey, hmacInput.toBytes());

    // Assemble: version || nonce || ciphertext || mac
    final payload = BytesBuilder()
      ..addByte(version)
      ..add(nonce)
      ..add(ciphertext)
      ..add(mac);

    return base64.encode(payload.toBytes());
  }

  /// Decrypt with a pre-computed conversation key.
  static String decryptWithConversationKey(
    Uint8List conversationKey,
    String payload,
  ) {
    final data = base64.decode(payload);

    if (data.length < 99) {
      throw FormatException('Payload too short: ${data.length} bytes');
    }

    final payloadVersion = data[0];
    if (payloadVersion != version) {
      throw FormatException('Unsupported NIP-44 version: $payloadVersion');
    }

    final nonce = data.sublist(1, 33);
    final ciphertext = data.sublist(33, data.length - 32);
    final mac = data.sublist(data.length - 32);

    // Derive message keys
    final keys = _deriveMessageKeys(conversationKey, Uint8List.fromList(nonce));

    // Verify HMAC (constant-time comparison)
    final hmacInput = BytesBuilder()
      ..add(nonce)
      ..add(ciphertext);
    final expectedMac = _hmacSha256(keys.hmacKey, hmacInput.toBytes());
    if (!_constantTimeEquals(mac, expectedMac)) {
      throw FormatException('Invalid MAC');
    }

    // Decrypt
    final padded = _chacha20Encrypt(
      keys.chachaKey,
      keys.chachaNonce,
      Uint8List.fromList(ciphertext),
    );

    // Unpad
    final plaintext = _unpad(padded);
    return utf8.decode(plaintext);
  }

  /// Derive ChaCha20 key, ChaCha20 nonce, and HMAC key from conversation key + nonce.
  static _MessageKeys _deriveMessageKeys(
    Uint8List conversationKey,
    Uint8List nonce,
  ) {
    // HKDF-expand with nonce as info, output 76 bytes
    final expanded = _hkdfExpand(conversationKey, nonce, 76);

    return _MessageKeys(
      chachaKey: Uint8List.fromList(expanded.sublist(0, 32)),
      chachaNonce: Uint8List.fromList(expanded.sublist(32, 44)),
      hmacKey: Uint8List.fromList(expanded.sublist(44, 76)),
    );
  }

  // ============================================================
  // Padding (NIP-44 custom scheme)
  // ============================================================

  static Uint8List _pad(List<int> plaintext) {
    final paddedLength = _calcPaddedLength(plaintext.length);
    final result = Uint8List(2 + paddedLength);

    // 2-byte big-endian length prefix
    result[0] = (plaintext.length >> 8) & 0xff;
    result[1] = plaintext.length & 0xff;

    // Copy plaintext
    result.setRange(2, 2 + plaintext.length, plaintext);

    // Remaining bytes are already zero (Uint8List default)
    return result;
  }

  static Uint8List _unpad(Uint8List padded) {
    if (padded.length < 2) {
      throw FormatException('Padded data too short');
    }

    final length = (padded[0] << 8) | padded[1];
    if (length < _minPlaintextSize ||
        length > _maxPlaintextSize ||
        length + 2 > padded.length) {
      throw FormatException('Invalid padding length: $length');
    }

    final expectedPaddedLen = _calcPaddedLength(length);
    if (padded.length != 2 + expectedPaddedLen) {
      throw FormatException('Invalid padded data length');
    }

    // Verify zero padding
    for (var i = 2 + length; i < padded.length; i++) {
      if (padded[i] != 0) {
        throw FormatException('Non-zero padding byte at position $i');
      }
    }

    return padded.sublist(2, 2 + length);
  }

  static int _calcPaddedLength(int unpaddedLength) {
    if (unpaddedLength <= 32) return 32;

    final nextPow2 = _nextPowerOf2(unpaddedLength - 1);
    final chunk = nextPow2 <= 256 ? 32 : nextPow2 ~/ 8;
    return ((unpaddedLength - 1) ~/ chunk + 1) * chunk;
  }

  static int _nextPowerOf2(int n) {
    if (n <= 0) return 1;
    n--;
    n |= n >> 1;
    n |= n >> 2;
    n |= n >> 4;
    n |= n >> 8;
    n |= n >> 16;
    return n + 1;
  }

  // ============================================================
  // Cryptographic primitives
  // ============================================================

  /// HKDF-extract using HMAC-SHA256.
  static Uint8List _hkdfExtract(List<int> salt, List<int> ikm) {
    return Uint8List.fromList(_hmacSha256(Uint8List.fromList(salt), ikm));
  }

  /// HKDF-expand using HMAC-SHA256.
  static Uint8List _hkdfExpand(Uint8List prk, Uint8List info, int length) {
    final n = (length + 31) ~/ 32;
    final result = BytesBuilder();
    var t = Uint8List(0);

    for (var i = 1; i <= n; i++) {
      final input = BytesBuilder()
        ..add(t)
        ..add(info)
        ..addByte(i);
      t = Uint8List.fromList(_hmacSha256(prk, input.toBytes()));
      result.add(t);
    }

    return Uint8List.fromList(result.toBytes().sublist(0, length));
  }

  /// HMAC-SHA256.
  static List<int> _hmacSha256(Uint8List key, List<int> data) {
    final hmac = crypto.Hmac(crypto.sha256, key);
    return hmac.convert(data).bytes;
  }

  /// ChaCha20 (IETF variant, RFC 7539) encryption/decryption.
  static Uint8List _chacha20Encrypt(
    Uint8List key,
    Uint8List nonce,
    Uint8List data,
  ) {
    // Use PointyCastle's ChaCha7539 (IETF variant with 96-bit nonce)
    final cipher = ChaCha7539Engine();
    cipher.init(true, ParametersWithIV(KeyParameter(key), nonce));
    return cipher.process(data);
  }

  /// Constant-time comparison to prevent timing attacks.
  static bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var result = 0;
    for (var i = 0; i < a.length; i++) {
      result |= a[i] ^ b[i];
    }
    return result == 0;
  }

  /// Convert a BigInt to a fixed-length byte array.
  static Uint8List _bigIntToBytes(BigInt value, int length) {
    final hexStr = value.toRadixString(16).padLeft(length * 2, '0');
    return Uint8List.fromList(hex.decode(hexStr));
  }
}

class _MessageKeys {
  final Uint8List chachaKey;
  final Uint8List chachaNonce;
  final Uint8List hmacKey;

  const _MessageKeys({
    required this.chachaKey,
    required this.chachaNonce,
    required this.hmacKey,
  });
}
