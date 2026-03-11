import 'package:bip340/bip340.dart' as bip340;

import '../core/event.dart';

/// BIP-340 Schnorr signature verification for Nostr events.
class Verifier {
  const Verifier._();

  /// Verify a Schnorr/BIP-340 signature.
  ///
  /// [publicKey] is a 64-char hex-encoded x-only public key.
  /// [message] is a 64-char hex-encoded message (typically the event ID).
  /// [signature] is a 128-char hex-encoded signature.
  static bool verify(String publicKey, String message, String signature) {
    try {
      return bip340.verify(publicKey, message, signature);
    } catch (_) {
      return false;
    }
  }

  /// Verify an event's signature and ID integrity.
  static bool verifyEvent(Event event) {
    return event.verify();
  }
}
