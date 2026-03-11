import 'dart:typed_data';

import 'package:bip39/bip39.dart' as bip39;
import 'package:convert/convert.dart';
import 'package:pointycastle/export.dart';

import '../core/key_pair.dart';

/// NIP-06: Basic key derivation from mnemonic seed phrase.
///
/// Derives Nostr key pairs from BIP-39 mnemonic words using the
/// derivation path `m/44'/1237'/0'/0/0`.
class KeyDerivation {
  const KeyDerivation._();

  /// The standard Nostr derivation path per NIP-06.
  static const String derivationPath = "m/44'/1237'/0'/0/0";

  /// Generate a new random mnemonic (12 words by default).
  static String generateMnemonic({int strength = 128}) {
    return bip39.generateMnemonic(strength: strength);
  }

  /// Validate a mnemonic phrase.
  static bool validateMnemonic(String mnemonic) {
    return bip39.validateMnemonic(mnemonic);
  }

  /// Derive a Nostr key pair from a mnemonic seed phrase.
  ///
  /// Uses BIP-39 to convert mnemonic to seed, then derives the private key
  /// using the NIP-06 derivation path `m/44'/1237'/0'/0/0`.
  ///
  /// [accountIndex] allows deriving multiple accounts (changes the path
  /// to `m/44'/1237'/<accountIndex>'/0/0`).
  static KeyPair deriveKeyPair(String mnemonic, {int accountIndex = 0}) {
    if (!validateMnemonic(mnemonic)) {
      throw ArgumentError('Invalid mnemonic phrase');
    }

    final seed = bip39.mnemonicToSeed(mnemonic);
    final privateKey = _derivePrivateKey(seed, accountIndex);
    return KeyPair.fromPrivateKey(privateKey);
  }

  /// Derive multiple key pairs from a single mnemonic.
  static List<KeyPair> deriveKeyPairs(
    String mnemonic, {
    int count = 1,
    int startIndex = 0,
  }) {
    return List.generate(
      count,
      (i) => deriveKeyPair(mnemonic, accountIndex: startIndex + i),
    );
  }

  /// Derive private key from seed using BIP-32 HD key derivation.
  static String _derivePrivateKey(Uint8List seed, int accountIndex) {
    // BIP-32 master key derivation
    final masterKey = _hmacSha512(
      Uint8List.fromList('Bitcoin seed'.codeUnits),
      seed,
    );

    var key = masterKey.sublist(0, 32);
    var chainCode = masterKey.sublist(32, 64);

    // Derive path: m/44'/1237'/<accountIndex>'/0/0
    final indices = [
      0x8000002C, // 44' (hardened)
      0x800004D5, // 1237' (hardened)
      0x80000000 + accountIndex, // accountIndex' (hardened)
      0, // 0
      0, // 0
    ];

    for (final index in indices) {
      final derived = _deriveChild(key, chainCode, index);
      key = derived.sublist(0, 32);
      chainCode = derived.sublist(32, 64);
    }

    return hex.encode(key);
  }

  /// BIP-32 child key derivation.
  static Uint8List _deriveChild(
    Uint8List parentKey,
    Uint8List parentChainCode,
    int index,
  ) {
    final data = Uint8List(37);

    if (index >= 0x80000000) {
      // Hardened child
      data[0] = 0x00;
      data.setRange(1, 33, parentKey);
    } else {
      // Normal child - compute public key
      final pubKey = _derivePublicKeyBytes(parentKey);
      data.setRange(0, 33, pubKey);
    }

    data[33] = (index >> 24) & 0xff;
    data[34] = (index >> 16) & 0xff;
    data[35] = (index >> 8) & 0xff;
    data[36] = index & 0xff;

    return _hmacSha512(parentChainCode, data);
  }

  /// Derive compressed public key bytes from private key bytes.
  static Uint8List _derivePublicKeyBytes(Uint8List privateKey) {
    final params = ECDomainParameters('secp256k1');
    final d = _bytesToBigInt(privateKey);
    final Q = params.G * d;
    return Q!.getEncoded(true);
  }

  /// HMAC-SHA512 using PointyCastle.
  static Uint8List _hmacSha512(Uint8List key, Uint8List data) {
    final hmac = HMac(SHA512Digest(), 128)..init(KeyParameter(key));
    return hmac.process(data);
  }

  static BigInt _bytesToBigInt(Uint8List bytes) {
    var result = BigInt.zero;
    for (final byte in bytes) {
      result = (result << 8) | BigInt.from(byte);
    }
    return result;
  }
}
