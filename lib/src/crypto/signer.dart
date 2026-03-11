import 'dart:math';

import 'package:bip340/bip340.dart' as bip340;
import 'package:convert/convert.dart';

/// BIP-340 Schnorr signature operations for Nostr events.
class Signer {
  const Signer._();

  /// Sign a message (event ID hash) with a private key using Schnorr/BIP-340.
  ///
  /// [privateKey] is a 64-char hex-encoded private key.
  /// [message] is a 64-char hex-encoded message (typically the event ID).
  /// [aux] is optional 64-char hex auxiliary randomness; generated if not provided.
  ///
  /// Returns a 128-char hex-encoded signature.
  static String sign(String privateKey, String message, [String? aux]) {
    aux ??= hex.encode(
      List<int>.generate(32, (_) => Random.secure().nextInt(256)),
    );
    return bip340.sign(privateKey, message, aux);
  }
}
