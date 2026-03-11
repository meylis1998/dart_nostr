import '../core/event.dart';
import '../core/event_kind.dart';

/// NIP-25: Reactions.
///
/// Kind 7 events for reacting to other events. Content is typically
/// "+" for like, "-" for dislike, or an emoji.
class Nip25 {
  const Nip25._();

  /// Create a reaction to an event.
  ///
  /// [content] is typically "+" (like), "-" (dislike), or an emoji.
  static Event createReaction({
    required String privateKey,
    required String eventId,
    required String eventPubkey,
    String content = '+',
    String? relayUrl,
    int? eventKind,
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      ['e', eventId, relayUrl ?? ''],
      ['p', eventPubkey],
      if (eventKind != null) ['k', eventKind.toString()],
      ...additionalTags,
    ];

    return Event.sign(
      kind: EventKind.reaction,
      content: content,
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Create a like reaction.
  static Event like({
    required String privateKey,
    required String eventId,
    required String eventPubkey,
    String? relayUrl,
  }) {
    return createReaction(
      privateKey: privateKey,
      eventId: eventId,
      eventPubkey: eventPubkey,
      content: '+',
      relayUrl: relayUrl,
    );
  }

  /// Create a dislike reaction.
  static Event dislike({
    required String privateKey,
    required String eventId,
    required String eventPubkey,
    String? relayUrl,
  }) {
    return createReaction(
      privateKey: privateKey,
      eventId: eventId,
      eventPubkey: eventPubkey,
      content: '-',
      relayUrl: relayUrl,
    );
  }

  /// Parse the reacted-to event ID from a reaction.
  static String? getReactedEventId(Event reaction) {
    if (reaction.kind != EventKind.reaction) return null;
    return reaction.getFirstTagValue('e');
  }

  /// Parse the reacted-to event author from a reaction.
  static String? getReactedAuthor(Event reaction) {
    if (reaction.kind != EventKind.reaction) return null;
    return reaction.getFirstTagValue('p');
  }

  /// Check if a reaction is a like.
  static bool isLike(Event reaction) =>
      reaction.kind == EventKind.reaction &&
      (reaction.content == '+' || reaction.content == '');

  /// Check if a reaction is a dislike.
  static bool isDislike(Event reaction) =>
      reaction.kind == EventKind.reaction && reaction.content == '-';

  /// Check if a reaction is a custom emoji.
  static bool isCustomEmoji(Event reaction) =>
      reaction.kind == EventKind.reaction &&
      reaction.content.startsWith(':') &&
      reaction.content.endsWith(':') &&
      reaction.content.length > 2;
}
