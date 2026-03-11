import 'package:bip340/bip340.dart' as bip340;

import '../core/event.dart';
import '../core/event_kind.dart';
import '../core/filter.dart';
import 'nip59.dart';

/// NIP-17: Private Direct Messages.
///
/// Implements private messaging using NIP-44 encryption wrapped in
/// NIP-59 gift wraps. This is the recommended replacement for NIP-04.
class Nip17 {
  const Nip17._();

  /// Send a private direct message.
  ///
  /// Creates a kind 14 event encrypted with NIP-44 and wrapped
  /// with NIP-59 gift wrap for metadata protection.
  static Event createDirectMessage({
    required String senderPrivateKey,
    required String recipientPubkey,
    required String content,
    String? replyToEventId,
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      ['p', recipientPubkey],
      if (replyToEventId != null) ['e', replyToEventId, '', 'reply'],
      ...additionalTags,
    ];

    // Create the kind 14 DM rumor (unsigned event)
    final rumor = Event.unsigned(
      kind: EventKind.directMessage,
      content: content,
      pubkey: bip340.getPublicKey(senderPrivateKey),
      tags: tags,
    );

    // Wrap it with NIP-59 gift wrap
    return Nip59.createGiftWrap(
      senderPrivateKey: senderPrivateKey,
      recipientPubkey: recipientPubkey,
      rumor: rumor,
    );
  }

  /// Decrypt and unwrap a received direct message.
  ///
  /// Takes a gift-wrapped event and returns the inner kind 14 DM.
  static Event unwrapDirectMessage({
    required String recipientPrivateKey,
    required Event giftWrap,
  }) {
    return Nip59.unwrapGiftWrap(
      recipientPrivateKey: recipientPrivateKey,
      giftWrap: giftWrap,
    );
  }

  /// Create a filter for fetching DMs sent to a pubkey.
  ///
  /// Note: Since DMs are gift-wrapped, you filter for kind 1059
  /// (gift wrap) addressed to the recipient, not kind 14 directly.
  static Filter dmFilter(String recipientPubkey) {
    return Filter(
      kinds: [EventKind.giftWrap],
      tags: {
        'p': [recipientPubkey],
      },
    );
  }
}
