import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:convert/convert.dart';
import 'package:pointycastle/export.dart';

import 'package:unorm_dart/unorm_dart.dart' as unorm;

import '../encoding/bech32.dart';

/// NIP-49: Private Key Encryption (`ncryptsec`).
///
/// Encrypts a private key with a password using scrypt + XChaCha20-Poly1305
/// and encodes the result as a bech32 `ncryptsec` string.
class Nip49 {
  const Nip49._();

  static const int _version = 0x02;

  /// Encrypt a private key with a password.
  ///
  /// Returns a bech32-encoded `ncryptsec1...` string.
  static String encrypt({
    required String privateKeyHex,
    required String password,
    int logN = 16,
    KeySecurity keySecurity = KeySecurity.unknown,
  }) {
    final random = Random.secure();

    // NFKC-normalize the password (basic normalization)
    final normalizedPassword = _normalizeNFKC(password);

    // Generate 16 bytes salt
    final salt = Uint8List(16);
    for (var i = 0; i < 16; i++) {
      salt[i] = random.nextInt(256);
    }

    // Derive key with scrypt
    final key = _scryptDerive(normalizedPassword, salt, logN);

    // Generate 24-byte nonce for XChaCha20
    final nonce = Uint8List(24);
    for (var i = 0; i < 24; i++) {
      nonce[i] = random.nextInt(256);
    }

    // Encrypt private key with XChaCha20-Poly1305
    final privKeyBytes = Uint8List.fromList(hex.decode(privateKeyHex));
    final ad = Uint8List.fromList([keySecurity.value]);
    final encrypted = _xchacha20Poly1305Encrypt(key, nonce, privKeyBytes, ad);

    // Build output: version(1) || logN(1) || salt(16) || nonce(24) || keySecurity(1) || encrypted(48)
    final output = Uint8List(1 + 1 + 16 + 24 + 1 + encrypted.length);
    output[0] = _version;
    output[1] = logN;
    output.setRange(2, 18, salt);
    output.setRange(18, 42, nonce);
    output[42] = keySecurity.value;
    output.setRange(43, 43 + encrypted.length, encrypted);

    return Bech32.encode('ncryptsec', output);
  }

  /// Decrypt an `ncryptsec` string to recover the private key.
  ///
  /// Returns the hex-encoded private key.
  static String decrypt({required String ncryptsec, required String password}) {
    final decoded = Bech32.decode(ncryptsec);
    if (decoded.hrp != 'ncryptsec') {
      throw FormatException('Expected ncryptsec prefix, got ${decoded.hrp}');
    }

    final data = decoded.data;
    if (data[0] != _version) {
      throw FormatException('Unsupported version: ${data[0]}');
    }

    final logN = data[1];
    final salt = Uint8List.fromList(data.sublist(2, 18));
    final nonce = Uint8List.fromList(data.sublist(18, 42));
    final keySec = data[42];
    final encrypted = Uint8List.fromList(data.sublist(43));

    // NFKC-normalize the password
    final normalizedPassword = _normalizeNFKC(password);

    // Derive key with scrypt
    final key = _scryptDerive(normalizedPassword, salt, logN);

    // Decrypt with XChaCha20-Poly1305
    final ad = Uint8List.fromList([keySec]);
    final privKeyBytes = _xchacha20Poly1305Decrypt(key, nonce, encrypted, ad);

    return hex.encode(privKeyBytes);
  }

  /// Derive a 32-byte key using scrypt.
  static Uint8List _scryptDerive(String password, Uint8List salt, int logN) {
    final scrypt = Scrypt()
      ..init(
        ScryptParameters(
          1 << logN, // N = 2^logN
          8, // r
          1, // p
          32, // dkLen
          salt,
        ),
      );

    final passwordBytes = Uint8List.fromList(utf8.encode(password));
    final key = Uint8List(32);
    scrypt.deriveKey(passwordBytes, 0, key, 0);
    return key;
  }

  /// XChaCha20-Poly1305 encrypt.
  ///
  /// XChaCha20 uses HChaCha20 to derive a subkey from the first 16 bytes
  /// of the 24-byte nonce, then runs ChaCha20-Poly1305 with the remaining
  /// 8 bytes (padded to 12 bytes) as the IETF nonce.
  static Uint8List _xchacha20Poly1305Encrypt(
    Uint8List key,
    Uint8List nonce,
    Uint8List plaintext,
    Uint8List aad,
  ) {
    // HChaCha20: derive subkey from key + first 16 bytes of nonce
    final subKey = _hchacha20(key, nonce.sublist(0, 16));

    // IETF nonce: 4 zero bytes + last 8 bytes of nonce
    final ietfNonce = Uint8List(12);
    ietfNonce.setRange(4, 12, nonce.sublist(16, 24));

    // ChaCha20-Poly1305 AEAD
    final cipher = ChaCha20Poly1305(ChaCha7539Engine(), Poly1305());
    final params = AEADParameters(
      KeyParameter(subKey),
      128, // tag length in bits
      ietfNonce,
      aad,
    );
    cipher.init(true, params);

    final output = Uint8List(plaintext.length + 16); // +16 for MAC
    var offset = cipher.processBytes(plaintext, 0, plaintext.length, output, 0);
    offset += cipher.doFinal(output, offset);

    return Uint8List.fromList(output.sublist(0, offset));
  }

  /// XChaCha20-Poly1305 decrypt.
  static Uint8List _xchacha20Poly1305Decrypt(
    Uint8List key,
    Uint8List nonce,
    Uint8List ciphertext,
    Uint8List aad,
  ) {
    final subKey = _hchacha20(key, nonce.sublist(0, 16));

    final ietfNonce = Uint8List(12);
    ietfNonce.setRange(4, 12, nonce.sublist(16, 24));

    final cipher = ChaCha20Poly1305(ChaCha7539Engine(), Poly1305());
    final params = AEADParameters(KeyParameter(subKey), 128, ietfNonce, aad);
    cipher.init(false, params);

    final output = Uint8List(ciphertext.length);
    var offset = cipher.processBytes(
      ciphertext,
      0,
      ciphertext.length,
      output,
      0,
    );
    offset += cipher.doFinal(output, offset);

    return Uint8List.fromList(output.sublist(0, offset));
  }

  /// HChaCha20: derive a 256-bit subkey from a 256-bit key and 128-bit nonce.
  static Uint8List _hchacha20(Uint8List key, Uint8List nonce) {
    // Initialize ChaCha state
    final state = Uint32List(16);

    // Constants "expand 32-byte k"
    state[0] = 0x61707865;
    state[1] = 0x3320646e;
    state[2] = 0x79622d32;
    state[3] = 0x6b206574;

    // Key
    for (var i = 0; i < 8; i++) {
      state[4 + i] = _loadLE32(key, i * 4);
    }

    // Nonce (16 bytes)
    for (var i = 0; i < 4; i++) {
      state[12 + i] = _loadLE32(nonce, i * 4);
    }

    // 20 rounds of ChaCha
    final working = Uint32List.fromList(state);
    for (var i = 0; i < 10; i++) {
      // Column rounds
      _quarterRound(working, 0, 4, 8, 12);
      _quarterRound(working, 1, 5, 9, 13);
      _quarterRound(working, 2, 6, 10, 14);
      _quarterRound(working, 3, 7, 11, 15);
      // Diagonal rounds
      _quarterRound(working, 0, 5, 10, 15);
      _quarterRound(working, 1, 6, 11, 12);
      _quarterRound(working, 2, 7, 8, 13);
      _quarterRound(working, 3, 4, 9, 14);
    }

    // Output first 4 and last 4 words
    final result = Uint8List(32);
    _storeLE32(result, 0, working[0]);
    _storeLE32(result, 4, working[1]);
    _storeLE32(result, 8, working[2]);
    _storeLE32(result, 12, working[3]);
    _storeLE32(result, 16, working[12]);
    _storeLE32(result, 20, working[13]);
    _storeLE32(result, 24, working[14]);
    _storeLE32(result, 28, working[15]);

    return result;
  }

  static void _quarterRound(Uint32List s, int a, int b, int c, int d) {
    s[a] = (s[a] + s[b]) & 0xFFFFFFFF;
    s[d] = _rotl32(s[d] ^ s[a], 16);
    s[c] = (s[c] + s[d]) & 0xFFFFFFFF;
    s[b] = _rotl32(s[b] ^ s[c], 12);
    s[a] = (s[a] + s[b]) & 0xFFFFFFFF;
    s[d] = _rotl32(s[d] ^ s[a], 8);
    s[c] = (s[c] + s[d]) & 0xFFFFFFFF;
    s[b] = _rotl32(s[b] ^ s[c], 7);
  }

  static int _rotl32(int v, int n) => ((v << n) | (v >> (32 - n))) & 0xFFFFFFFF;

  static int _loadLE32(Uint8List data, int offset) =>
      data[offset] |
      (data[offset + 1] << 8) |
      (data[offset + 2] << 16) |
      (data[offset + 3] << 24);

  static void _storeLE32(Uint8List data, int offset, int value) {
    data[offset] = value & 0xFF;
    data[offset + 1] = (value >> 8) & 0xFF;
    data[offset + 2] = (value >> 16) & 0xFF;
    data[offset + 3] = (value >> 24) & 0xFF;
  }

  /// NFKC normalization for password strings (required by NIP-49).
  static String _normalizeNFKC(String input) {
    return unorm.nfkc(input);
  }
}

/// Key security level for NIP-49.
enum KeySecurity {
  /// The client does not track whether the key has been handled securely.
  unknown(0x00),

  /// The key has been known to be handled insecurely (e.g., copied to clipboard).
  insecure(0x01),

  /// The key has been handled securely (never exposed outside of secure storage).
  secure(0x02);

  final int value;
  const KeySecurity(this.value);

  static KeySecurity fromValue(int v) => KeySecurity.values.firstWhere(
    (s) => s.value == v,
    orElse: () => KeySecurity.unknown,
  );
}
