import 'dart:math';

import '../core/event.dart';
import '../core/event_kind.dart';
import '../core/key_pair.dart';
import '../crypto/nip44.dart';

/// NIP-59: Gift Wrap.
///
/// Provides two layers of encryption for maximum metadata protection:
/// 1. **Seal** (kind 13): The rumor encrypted with NIP-44 for the recipient
/// 2. **Gift Wrap** (kind 1059): The seal encrypted with a random one-time key
///
/// This prevents relays and observers from knowing who sent the message.
class Nip59 {
  const Nip59._();

  /// Create a gift-wrapped event.
  ///
  /// Wraps a rumor (unsigned event) in a seal, then wraps the seal in a
  /// gift wrap using a random one-time key for metadata protection.
  static Event createGiftWrap({
    required String senderPrivateKey,
    required String recipientPubkey,
    required Event rumor,
  }) {
    // Step 1: Create a seal (kind 13) - encrypt the rumor for recipient
    final sealContent = Nip44.encrypt(
      senderPrivateKey,
      recipientPubkey,
      rumor.toJsonString(),
    );

    final seal = Event.sign(
      kind: EventKind.seal,
      content: sealContent,
      tags: [],
      privateKey: senderPrivateKey,
    );

    // Step 2: Create a gift wrap (kind 1059) using a random one-time key
    final oneTimeKey = KeyPair.generate();

    final wrapContent = Nip44.encrypt(
      oneTimeKey.privateKey,
      recipientPubkey,
      seal.toJsonString(),
    );

    // Randomize the timestamp (within a 2-day window) for metadata protection
    final random = Random.secure();
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final randomizedTimestamp = now - 86400 + random.nextInt(172800); // ±1 day

    return Event.sign(
      kind: EventKind.giftWrap,
      content: wrapContent,
      tags: [
        ['p', recipientPubkey],
      ],
      privateKey: oneTimeKey.privateKey,
      createdAt: randomizedTimestamp,
    );
  }

  /// Unwrap a gift-wrapped event to get the inner rumor.
  ///
  /// Decrypts the gift wrap to get the seal, then decrypts the seal
  /// to get the original unsigned event (rumor).
  static Event unwrapGiftWrap({
    required String recipientPrivateKey,
    required Event giftWrap,
  }) {
    if (giftWrap.kind != EventKind.giftWrap) {
      throw ArgumentError(
        'Expected kind ${EventKind.giftWrap}, got ${giftWrap.kind}',
      );
    }

    // Step 1: Decrypt the gift wrap to get the seal
    final sealJson = Nip44.decrypt(
      recipientPrivateKey,
      giftWrap.pubkey,
      giftWrap.content,
    );
    final seal = Event.fromJsonString(sealJson);

    if (seal.kind != EventKind.seal) {
      throw FormatException('Inner event is not a seal (kind ${seal.kind})');
    }

    // Step 2: Decrypt the seal to get the rumor
    final rumorJson = Nip44.decrypt(
      recipientPrivateKey,
      seal.pubkey,
      seal.content,
    );

    return Event.fromJsonString(rumorJson);
  }

  /// Create a seal (kind 13) without the gift wrap.
  ///
  /// Useful for custom wrapping scenarios.
  static Event createSeal({
    required String senderPrivateKey,
    required String recipientPubkey,
    required Event rumor,
  }) {
    final encryptedContent = Nip44.encrypt(
      senderPrivateKey,
      recipientPubkey,
      rumor.toJsonString(),
    );

    return Event.sign(
      kind: EventKind.seal,
      content: encryptedContent,
      tags: [],
      privateKey: senderPrivateKey,
    );
  }
}
