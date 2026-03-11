import 'dart:math';

import 'package:bip340/bip340.dart' as bip340;
import 'package:convert/convert.dart';

/// A Nostr key pair consisting of a private key and its corresponding public key.
///
/// Keys are stored as lowercase hex-encoded strings. The public key is the
/// x-only (32-byte) representation per BIP-340/Schnorr.
class KeyPair {
  /// The private key as a 64-character lowercase hex string.
  final String privateKey;

  /// The x-only public key as a 64-character lowercase hex string.
  final String publicKey;

  const KeyPair({required this.privateKey, required this.publicKey});

  /// Generate a random key pair using a cryptographically secure random source.
  factory KeyPair.generate() {
    final random = Random.secure();
    // Generate random 32 bytes for private key
    // Retry on the astronomically rare chance it's not a valid secp256k1 scalar
    while (true) {
      final bytes = List<int>.generate(32, (_) => random.nextInt(256));
      final privateKey = hex.encode(bytes);
      try {
        final publicKey = bip340.getPublicKey(privateKey);
        return KeyPair(privateKey: privateKey, publicKey: publicKey);
      } catch (_) {
        continue;
      }
    }
  }

  /// Create a key pair from an existing private key (hex-encoded).
  ///
  /// Derives the corresponding public key automatically.
  factory KeyPair.fromPrivateKey(String privateKey) {
    final normalized = privateKey.toLowerCase();
    final publicKey = bip340.getPublicKey(normalized);
    return KeyPair(privateKey: normalized, publicKey: publicKey);
  }

  /// Check if a hex string is a valid private key.
  static bool isValidPrivateKey(String key) {
    if (key.length != 64) return false;
    try {
      hex.decode(key);
      bip340.getPublicKey(key);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Check if a hex string is a valid public key (64-char hex).
  static bool isValidPublicKey(String key) {
    if (key.length != 64) return false;
    try {
      hex.decode(key);
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is KeyPair &&
          privateKey == other.privateKey &&
          publicKey == other.publicKey;

  @override
  int get hashCode => Object.hash(privateKey, publicKey);

  @override
  String toString() => 'KeyPair(publicKey: $publicKey)';
}
