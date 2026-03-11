import '../core/event.dart';

/// NIP-A4: Public Messages.
///
/// Kind 24 for public messages directed at specific recipients.
/// Unlike text notes, these explicitly tag recipients with relay hints.
/// No threading — no `e` tags allowed.
class NipA4 {
  const NipA4._();

  /// Public message kind.
  static const int publicMessageKind = 24;

  /// Create a public message (kind 24).
  static Event createPublicMessage({
    required String privateKey,
    required String content,
    required List<Recipient> recipients,
    int? expiration,
    String? quoteEventId,
    String? quoteRelay,
    String? quotePubkey,
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      for (final r in recipients)
        ['p', r.pubkey, if (r.relayUrl != null) r.relayUrl!],
      if (expiration != null) ['expiration', expiration.toString()],
      if (quoteEventId != null)
        [
          'q',
          quoteEventId,
          quoteRelay ?? '',
          if (quotePubkey != null) quotePubkey,
        ],
      ...additionalTags,
    ];

    return Event.sign(
      kind: publicMessageKind,
      content: content,
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Parse recipients from a public message event.
  static List<Recipient> parseRecipients(Event event) {
    return event
        .getTagsByName('p')
        .where((t) => t.length >= 2)
        .map(
          (t) => Recipient(pubkey: t[1], relayUrl: t.length > 2 ? t[2] : null),
        )
        .toList();
  }

  /// Check if an event is a public message.
  static bool isPublicMessage(Event event) => event.kind == publicMessageKind;
}

/// A message recipient with optional relay hint.
class Recipient {
  final String pubkey;
  final String? relayUrl;

  const Recipient({required this.pubkey, this.relayUrl});
}
